"""
TerraFusion Hybrid LLM Service

The world's first government hybrid LLM system combining local privacy
with open source reasoning power for Benton County operations.
"""

import asyncio
import logging
from typing import Dict, List, Optional, Union, Any
from dataclasses import dataclass
from enum import Enum
import yaml
import json
from pathlib import Path

from .query_router import QueryRouter, ModelSelection, QueryComplexity
from .local_models import OllamaClient
from .gpt_oss_client import GPTOSSClient
from .privacy_analyzer import PrivacyAnalyzer
from .safety_monitor import SafetyMonitor
from .tools.browser_tool import BrowserTool
from .tools.python_tool import PythonTool
from .tools.county_tool import BentonCountyTool

logger = logging.getLogger(__name__)


class ModelType(Enum):
    """Available model types in the hybrid system"""
    OLLAMA_LLAMA2 = "ollama-llama2-7b"
    OLLAMA_CODELLAMA = "ollama-codellama-7b"
    OLLAMA_MISTRAL = "ollama-mistral-7b"
    GPT_OSS_20B = "gpt-oss-20b"
    GPT_OSS_120B = "gpt-oss-120b"


@dataclass
class QueryRequest:
    """Request structure for hybrid LLM queries"""
    query: str
    context: Optional[Dict[str, Any]] = None
    user_id: Optional[str] = None
    session_id: Optional[str] = None
    privacy_level: Optional[str] = None
    max_tokens: int = 2048
    temperature: float = 1.0
    tools_enabled: bool = True


@dataclass
class QueryResponse:
    """Response structure from hybrid LLM system"""
    content: str
    model_used: ModelType
    reasoning: Optional[str] = None
    privacy_classification: Optional[str] = None
    complexity_score: Optional[float] = None
    response_time: Optional[float] = None
    tools_used: Optional[List[str]] = None
    confidence_score: Optional[float] = None
    citations: Optional[List[str]] = None


class HybridLLMService:
    """
    TerraFusion Hybrid LLM Service
    
    Intelligently routes queries between local models (privacy-sensitive)
    and gpt-oss models (advanced reasoning) with integrated tools for
    Benton County property assessment and government operations.
    """
    
    def __init__(
        self,
        config_path: Optional[str] = None,
        local_models_config: Optional[str] = None,
        gpt_oss_config: Optional[str] = None,
        routing_config: Optional[str] = None
    ):
        """Initialize the hybrid LLM service"""
        self.config = self._load_config(config_path or "config/hybrid_llm.yaml")
        
        # Initialize components
        self.privacy_analyzer = PrivacyAnalyzer()
        self.safety_monitor = SafetyMonitor()
        self.query_router = QueryRouter(routing_config)
        
        # Initialize model clients
        self.ollama_client = OllamaClient(local_models_config)
        self.gpt_oss_client = GPTOSSClient(gpt_oss_config)
        
        # Initialize tools
        self.tools = {
            "browser": BrowserTool(),
            "python": PythonTool(),
            "county": BentonCountyTool()
        }
        
        # Performance tracking
        self.query_count = 0
        self.model_usage_stats = {model: 0 for model in ModelType}
        
        logger.info("TerraFusion Hybrid LLM Service initialized successfully")
    
    async def query(
        self, 
        request: Union[str, QueryRequest]
    ) -> QueryResponse:
        """
        Process a query through the hybrid LLM system
        
        Args:
            request: Query string or QueryRequest object
            
        Returns:
            QueryResponse with answer and metadata
        """
        # Convert string to QueryRequest if needed
        if isinstance(request, str):
            request = QueryRequest(query=request)
        
        start_time = asyncio.get_event_loop().time()
        
        try:
            # Step 1: Privacy analysis
            privacy_result = await self.privacy_analyzer.analyze(request.query)
            
            # Step 2: Safety check
            safety_result = await self.safety_monitor.check_query(request.query)
            if not safety_result.is_safe:
                return QueryResponse(
                    content=f"Query blocked for safety: {safety_result.reason}",
                    model_used=ModelType.OLLAMA_LLAMA2,
                    privacy_classification="BLOCKED"
                )
            
            # Step 3: Route query to appropriate model
            routing_decision = await self.query_router.route_query(
                query=request.query,
                privacy_level=privacy_result.classification,
                context=request.context
            )
            
            # Step 4: Execute query with selected model
            response = await self._execute_query(request, routing_decision)
            
            # Step 5: Post-process and add metadata
            response.privacy_classification = privacy_result.classification
            response.complexity_score = routing_decision.complexity_score
            response.response_time = asyncio.get_event_loop().time() - start_time
            
            # Update statistics
            self.query_count += 1
            self.model_usage_stats[response.model_used] += 1
            
            logger.info(f"Query processed: {response.model_used.value} in {response.response_time:.2f}s")
            return response
            
        except Exception as e:
            logger.error(f"Error processing query: {str(e)}")
            return QueryResponse(
                content=f"Error processing query: {str(e)}",
                model_used=ModelType.OLLAMA_LLAMA2,
                response_time=asyncio.get_event_loop().time() - start_time
            )
    
    async def _execute_query(
        self, 
        request: QueryRequest, 
        routing_decision: Any
    ) -> QueryResponse:
        """Execute query with the selected model and tools"""
        
        model_type = routing_decision.selected_model
        
        # Prepare tools if needed
        available_tools = []
        if request.tools_enabled and routing_decision.requires_tools:
            available_tools = [
                tool for tool_name, tool in self.tools.items()
                if tool_name in routing_decision.recommended_tools
            ]
        
        # Execute with appropriate model
        if model_type in [ModelType.OLLAMA_LLAMA2, ModelType.OLLAMA_CODELLAMA, ModelType.OLLAMA_MISTRAL]:
            response_content = await self.ollama_client.generate(
                query=request.query,
                model=model_type.value,
                max_tokens=request.max_tokens,
                temperature=request.temperature,
                context=request.context
            )
            reasoning = None
            tools_used = []
            
        else:  # gpt-oss models
            result = await self.gpt_oss_client.generate(
                query=request.query,
                model=model_type.value,
                max_tokens=request.max_tokens,
                temperature=request.temperature,
                tools=available_tools,
                context=request.context
            )
            response_content = result.content
            reasoning = result.reasoning
            tools_used = result.tools_used or []
        
        return QueryResponse(
            content=response_content,
            model_used=model_type,
            reasoning=reasoning,
            tools_used=tools_used,
            confidence_score=0.9  # TODO: Implement confidence scoring
        )
    
    def _load_config(self, config_path: str) -> Dict[str, Any]:
        """Load configuration from YAML file"""
        try:
            with open(config_path, 'r') as f:
                return yaml.safe_load(f)
        except FileNotFoundError:
            logger.warning(f"Config file not found: {config_path}, using defaults")
            return self._get_default_config()
    
    def _get_default_config(self) -> Dict[str, Any]:
        """Get default configuration"""
        return {
            "models": {
                "ollama": {
                    "endpoint": "http://localhost:11434",
                    "models": ["llama2:7b", "codellama:7b", "mistral:7b"]
                },
                "gpt_oss": {
                    "model_path": "./models/",
                    "inference_backend": "vllm"
                }
            },
            "routing": {
                "privacy_threshold": 0.8,
                "complexity_thresholds": {
                    "simple": 0.3,
                    "medium": 0.7,
                    "complex": 1.0
                }
            },
            "tools": {
                "browser": {"enabled": True, "timeout": 30},
                "python": {"enabled": True, "timeout": 60},
                "county": {"enabled": True, "database_path": "./data/benton_county.db"}
            }
        }
    
    async def health_check(self) -> Dict[str, Any]:
        """Check health of all system components"""
        health_status = {
            "service": "healthy",
            "components": {},
            "statistics": {
                "total_queries": self.query_count,
                "model_usage": dict(self.model_usage_stats)
            }
        }
        
        # Check Ollama
        try:
            ollama_health = await self.ollama_client.health_check()
            health_status["components"]["ollama"] = ollama_health
        except Exception as e:
            health_status["components"]["ollama"] = {"status": "unhealthy", "error": str(e)}
        
        # Check gpt-oss
        try:
            gpt_oss_health = await self.gpt_oss_client.health_check()
            health_status["components"]["gpt_oss"] = gpt_oss_health
        except Exception as e:
            health_status["components"]["gpt_oss"] = {"status": "unhealthy", "error": str(e)}
        
        # Check tools
        for tool_name, tool in self.tools.items():
            try:
                tool_health = await tool.health_check()
                health_status["components"][f"tool_{tool_name}"] = tool_health
            except Exception as e:
                health_status["components"][f"tool_{tool_name}"] = {"status": "unhealthy", "error": str(e)}
        
        return health_status
    
    async def get_metrics(self) -> Dict[str, Any]:
        """Get performance and usage metrics"""
        return {
            "total_queries": self.query_count,
            "model_usage_distribution": {
                model.value: count / max(self.query_count, 1) 
                for model, count in self.model_usage_stats.items()
            },
            "privacy_distribution": await self.privacy_analyzer.get_stats(),
            "routing_stats": await self.query_router.get_stats(),
            "tool_usage": {
                tool_name: await tool.get_usage_stats()
                for tool_name, tool in self.tools.items()
            }
        }
    
    async def shutdown(self):
        """Gracefully shutdown the hybrid service"""
        logger.info("Shutting down TerraFusion Hybrid LLM Service...")
        
        # Shutdown clients
        await self.ollama_client.shutdown()
        await self.gpt_oss_client.shutdown()
        
        # Shutdown tools
        for tool in self.tools.values():
            await tool.shutdown()
        
        logger.info("Hybrid LLM Service shutdown complete")


# Example usage and testing
if __name__ == "__main__":
    import asyncio
    
    async def main():
        # Initialize service
        service = HybridLLMService()
        
        # Test queries
        test_queries = [
            "What is the average property value in Benton County?",  # Should use local model
            "Analyze the complex relationship between property size, age, location, and market trends in Benton County, considering economic factors and demographic changes over the past decade.",  # Should use gpt-oss
            "Calculate the building cost per square foot for a 2500 sq ft residential property in Corvallis with premium finishes",  # Should use tools
        ]
        
        for query in test_queries:
            print(f"\nQuery: {query}")
            response = await service.query(query)
            print(f"Model: {response.model_used.value}")
            print(f"Response: {response.content[:200]}...")
            if response.tools_used:
                print(f"Tools used: {response.tools_used}")
        
        # Health check
        health = await service.health_check()
        print(f"\nHealth Status: {health}")
        
        # Cleanup
        await service.shutdown()
    
    asyncio.run(main())
