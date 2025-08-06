"""
GPT-OSS Client for TerraFusion Hybrid LLM System

Integrates OpenAI's gpt-oss models (20b and 120b) with tool support
for advanced reasoning in Benton County property assessment.
"""

import asyncio
import logging
import json
import subprocess
import tempfile
from typing import Dict, List, Optional, Any, Union
from dataclasses import dataclass
from pathlib import Path
import aiohttp
import yaml

logger = logging.getLogger(__name__)


@dataclass
class GPTOSSResult:
    """Result from gpt-oss model inference"""
    content: str
    reasoning: Optional[str] = None
    tools_used: Optional[List[str]] = None
    model_info: Optional[Dict[str, Any]] = None
    usage_stats: Optional[Dict[str, Any]] = None


class GPTOSSClient:
    """
    Client for OpenAI gpt-oss models
    
    Supports both 20b and 120b models with tool integration
    for advanced reasoning in government property assessment.
    """
    
    def __init__(self, config_path: Optional[str] = None):
        self.config = self._load_config(config_path)
        self.base_url = self.config.get('base_url', 'http://localhost:8000')
        self.model_path = Path(self.config.get('model_path', './models'))
        self.inference_backend = self.config.get('inference_backend', 'vllm')
        
        # Available models
        self.available_models = {
            'gpt-oss-20b': {
                'path': self.model_path / 'gpt-oss-20b',
                'memory_gb': 40,
                'recommended_for': ['medium_complexity', 'tool_usage']
            },
            'gpt-oss-120b': {
                'path': self.model_path / 'gpt-oss-120b', 
                'memory_gb': 240,
                'recommended_for': ['high_complexity', 'advanced_reasoning']
            }
        }
        
        # Server management
        self.server_processes = {}
        self.server_ports = {'gpt-oss-20b': 8000, 'gpt-oss-120b': 8001}
        
        # Statistics
        self.usage_stats = {
            'queries_processed': 0,
            'models_used': {model: 0 for model in self.available_models},
            'tools_invoked': 0,
            'average_response_time': 0.0
        }
        
        logger.info("GPT-OSS Client initialized")
    
    async def generate(
        self,
        query: str,
        model: str = "gpt-oss-20b",
        max_tokens: int = 2048,
        temperature: float = 1.0,
        tools: Optional[List[Any]] = None,
        context: Optional[Dict[str, Any]] = None
    ) -> GPTOSSResult:
        """
        Generate response using gpt-oss model
        
        Args:
            query: Input query
            model: Model name (gpt-oss-20b or gpt-oss-120b)
            max_tokens: Maximum response tokens
            temperature: Sampling temperature
            tools: Available tools for the model
            context: Additional context
            
        Returns:
            GPTOSSResult with response and metadata
        """
        start_time = asyncio.get_event_loop().time()
        
        try:
            # Ensure model server is running
            await self._ensure_server_running(model)
            
            # Prepare request payload
            payload = await self._prepare_payload(
                query, model, max_tokens, temperature, tools, context
            )
            
            # Make request to model server
            result = await self._make_request(model, payload)
            
            # Process response
            response = await self._process_response(result, tools)
            
            # Update statistics
            response_time = asyncio.get_event_loop().time() - start_time
            await self._update_stats(model, response_time, tools)
            
            return response
            
        except Exception as e:
            logger.error(f"Error generating with {model}: {str(e)}")
            raise
    
    async def _ensure_server_running(self, model: str):
        """Ensure the model server is running"""
        if model not in self.server_processes or not self._is_server_healthy(model):
            await self._start_model_server(model)
    
    async def _start_model_server(self, model: str):
        """Start a model server for the specified model"""
        if model not in self.available_models:
            raise ValueError(f"Unknown model: {model}")
        
        model_info = self.available_models[model]
        port = self.server_ports[model]
        
        # Check if model files exist
        model_path = model_info['path']
        if not model_path.exists():
            logger.warning(f"Model not found at {model_path}, attempting download...")
            await self._download_model(model)
        
        # Start server
        cmd = [
            'python', '-m', 'gpt_oss.responses_api.serve',
            '--checkpoint', str(model_path),
            '--port', str(port),
            '--inference-backend', self.inference_backend
        ]
        
        logger.info(f"Starting {model} server on port {port}")
        
        process = await asyncio.create_subprocess_exec(
            *cmd,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE
        )
        
        self.server_processes[model] = process
        
        # Wait for server to be ready
        await self._wait_for_server_ready(model, port, timeout=60)
        logger.info(f"{model} server started successfully")
    
    async def _download_model(self, model: str):
        """Download model if not present"""
        logger.info(f"Downloading {model}...")
        
        # Create model directory
        model_path = self.available_models[model]['path']
        model_path.mkdir(parents=True, exist_ok=True)
        
        # Use gpt-oss download utility
        cmd = ['python', '-m', 'gpt_oss.download', '--model', model, '--output', str(model_path)]
        
        process = await asyncio.create_subprocess_exec(
            *cmd,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE
        )
        
        stdout, stderr = await process.communicate()
        
        if process.returncode != 0:
            raise RuntimeError(f"Failed to download {model}: {stderr.decode()}")
        
        logger.info(f"Successfully downloaded {model}")
    
    async def _wait_for_server_ready(self, model: str, port: int, timeout: int = 60):
        """Wait for server to be ready"""
        url = f"http://localhost:{port}/health"
        
        for _ in range(timeout):
            try:
                async with aiohttp.ClientSession() as session:
                    async with session.get(url, timeout=1) as response:
                        if response.status == 200:
                            return
            except:
                pass
            
            await asyncio.sleep(1)
        
        raise TimeoutError(f"Server for {model} did not start within {timeout} seconds")
    
    def _is_server_healthy(self, model: str) -> bool:
        """Check if model server is healthy"""
        if model not in self.server_processes:
            return False
        
        process = self.server_processes[model]
        return process.returncode is None
    
    async def _prepare_payload(
        self,
        query: str,
        model: str,
        max_tokens: int,
        temperature: float,
        tools: Optional[List[Any]],
        context: Optional[Dict[str, Any]]
    ) -> Dict[str, Any]:
        """Prepare request payload for gpt-oss API"""
        
        # Base payload
        payload = {
            "model": model,
            "messages": [
                {
                    "role": "system",
                    "content": self._get_system_prompt(tools, context)
                },
                {
                    "role": "user", 
                    "content": query
                }
            ],
            "max_tokens": max_tokens,
            "temperature": temperature,
            "stream": False
        }
        
        # Add tool definitions if provided
        if tools:
            payload["tools"] = [await self._serialize_tool(tool) for tool in tools]
        
        return payload
    
    def _get_system_prompt(
        self, 
        tools: Optional[List[Any]], 
        context: Optional[Dict[str, Any]]
    ) -> str:
        """Generate system prompt with tool definitions and context"""
        
        prompt_parts = [
            "You are TerraFusion AI, a specialized assistant for Benton County property assessment and government operations.",
            "",
            "Your capabilities include:",
            "- Advanced reasoning about property values, building costs, and market analysis",
            "- Access to Benton County specific data and regulations", 
            "- Complex multi-step problem solving",
            "- Integration with specialized tools for research and calculations",
            "",
            "Always provide detailed reasoning for your conclusions, especially for property assessments and cost estimates.",
        ]
        
        # Add Benton County context
        if context and 'benton_county' in context:
            prompt_parts.extend([
                "",
                "BENTON COUNTY CONTEXT:",
                f"- Base region: Benton County, Oregon",
                f"- Subregions: Corvallis (1.05x), Albany (1.02x), Philomath (0.98x)",
                f"- Current date: {context.get('date', 'Unknown')}",
            ])
        
        # Add tool descriptions
        if tools:
            prompt_parts.extend([
                "",
                "AVAILABLE TOOLS:",
            ])
            
            for tool in tools:
                tool_desc = getattr(tool, 'description', f"Tool: {tool.__class__.__name__}")
                prompt_parts.append(f"- {tool_desc}")
        
        return "\n".join(prompt_parts)
    
    async def _serialize_tool(self, tool: Any) -> Dict[str, Any]:
        """Serialize tool for API request"""
        return {
            "type": "function",
            "function": {
                "name": tool.__class__.__name__.lower(),
                "description": getattr(tool, 'description', ''),
                "parameters": getattr(tool, 'parameters', {})
            }
        }
    
    async def _make_request(self, model: str, payload: Dict[str, Any]) -> Dict[str, Any]:
        """Make request to model server"""
        port = self.server_ports[model]
        url = f"http://localhost:{port}/v1/chat/completions"
        
        async with aiohttp.ClientSession() as session:
            async with session.post(
                url,
                json=payload,
                timeout=aiohttp.ClientTimeout(total=300)  # 5 minute timeout
            ) as response:
                
                if response.status != 200:
                    error_text = await response.text()
                    raise RuntimeError(f"API request failed: {response.status} - {error_text}")
                
                return await response.json()
    
    async def _process_response(
        self, 
        result: Dict[str, Any], 
        tools: Optional[List[Any]]
    ) -> GPTOSSResult:
        """Process response from gpt-oss API"""
        
        # Extract message content
        choices = result.get('choices', [])
        if not choices:
            raise ValueError("No response choices returned")
        
        message = choices[0].get('message', {})
        content = message.get('content', '')
        
        # Check for tool calls
        tool_calls = message.get('tool_calls', [])
        tools_used = []
        reasoning = None
        
        if tool_calls and tools:
            # Process tool calls
            for tool_call in tool_calls:
                function_name = tool_call.get('function', {}).get('name', '')
                tools_used.append(function_name)
                
                # Execute tool if available
                matching_tool = next(
                    (t for t in tools if t.__class__.__name__.lower() == function_name),
                    None
                )
                
                if matching_tool:
                    try:
                        tool_args = json.loads(tool_call.get('function', {}).get('arguments', '{}'))
                        tool_result = await matching_tool.execute(**tool_args)
                        
                        # Append tool result to content
                        content += f"\n\nTool Result ({function_name}): {tool_result}"
                        
                    except Exception as e:
                        logger.error(f"Error executing tool {function_name}: {str(e)}")
                        content += f"\n\nTool Error ({function_name}): {str(e)}"
        
        # Extract reasoning if present (look for chain-of-thought markers)
        if "Reasoning:" in content or "Analysis:" in content:
            parts = content.split("Reasoning:")
            if len(parts) > 1:
                reasoning = parts[1].split("Conclusion:")[0].strip()
            else:
                parts = content.split("Analysis:")
                if len(parts) > 1:
                    reasoning = parts[1].split("Result:")[0].strip()
        
        return GPTOSSResult(
            content=content,
            reasoning=reasoning,
            tools_used=tools_used,
            model_info={
                'model': result.get('model', ''),
                'usage': result.get('usage', {})
            },
            usage_stats=result.get('usage', {})
        )
    
    async def _update_stats(
        self, 
        model: str, 
        response_time: float, 
        tools: Optional[List[Any]]
    ):
        """Update usage statistics"""
        self.usage_stats['queries_processed'] += 1
        self.usage_stats['models_used'][model] += 1
        
        if tools:
            self.usage_stats['tools_invoked'] += len(tools)
        
        # Update average response time
        current_avg = self.usage_stats['average_response_time']
        total_queries = self.usage_stats['queries_processed']
        
        self.usage_stats['average_response_time'] = (
            (current_avg * (total_queries - 1) + response_time) / total_queries
        )
    
    def _load_config(self, config_path: Optional[str]) -> Dict[str, Any]:
        """Load configuration"""
        if config_path and Path(config_path).exists():
            with open(config_path, 'r') as f:
                return yaml.safe_load(f)
        
        return {
            'base_url': 'http://localhost:8000',
            'model_path': './models',
            'inference_backend': 'vllm'
        }
    
    async def health_check(self) -> Dict[str, Any]:
        """Check health of gpt-oss services"""
        health_status = {
            'service': 'gpt_oss_client',
            'status': 'healthy',
            'models': {}
        }
        
        for model in self.available_models:
            try:
                if self._is_server_healthy(model):
                    port = self.server_ports[model]
                    url = f"http://localhost:{port}/health"
                    
                    async with aiohttp.ClientSession() as session:
                        async with session.get(url, timeout=5) as response:
                            if response.status == 200:
                                health_status['models'][model] = 'healthy'
                            else:
                                health_status['models'][model] = 'unhealthy'
                else:
                    health_status['models'][model] = 'not_running'
                    
            except Exception as e:
                health_status['models'][model] = f'error: {str(e)}'
        
        return health_status
    
    async def get_usage_stats(self) -> Dict[str, Any]:
        """Get usage statistics"""
        return self.usage_stats.copy()
    
    async def shutdown(self):
        """Shutdown all model servers"""
        logger.info("Shutting down gpt-oss servers...")
        
        for model, process in self.server_processes.items():
            if process and process.returncode is None:
                logger.info(f"Stopping {model} server...")
                process.terminate()
                try:
                    await asyncio.wait_for(process.wait(), timeout=10)
                except asyncio.TimeoutError:
                    logger.warning(f"Force killing {model} server...")
                    process.kill()
        
        self.server_processes.clear()
        logger.info("All gpt-oss servers stopped")


# Example usage
if __name__ == "__main__":
    import asyncio
    
    async def test_gpt_oss():
        client = GPTOSSClient()
        
        # Test basic generation
        query = "Analyze the property value trends in Benton County for residential properties"
        
        try:
            result = await client.generate(
                query=query,
                model="gpt-oss-20b",
                max_tokens=1000
            )
            
            print(f"Query: {query}")
            print(f"Response: {result.content}")
            print(f"Reasoning: {result.reasoning}")
            print(f"Tools used: {result.tools_used}")
            
        except Exception as e:
            print(f"Error: {str(e)}")
        
        # Health check
        health = await client.health_check()
        print(f"Health: {health}")
        
        # Cleanup
        await client.shutdown()
    
    asyncio.run(test_gpt_oss())
