"""
Smart Query Router for TerraFusion Hybrid LLM System

Intelligently routes queries between local models and gpt-oss models
based on privacy requirements, complexity analysis, and tool needs.
"""

import asyncio
import logging
from typing import Dict, List, Optional, Any, Set
from dataclasses import dataclass
from enum import Enum
import re
import yaml
import numpy as np
from pathlib import Path

logger = logging.getLogger(__name__)


class ModelSelection(Enum):
    """Available models for query routing"""
    OLLAMA_LLAMA2 = "ollama-llama2-7b"
    OLLAMA_CODELLAMA = "ollama-codellama-7b" 
    OLLAMA_MISTRAL = "ollama-mistral-7b"
    GPT_OSS_20B = "gpt-oss-20b"
    GPT_OSS_120B = "gpt-oss-120b"


class QueryComplexity(Enum):
    """Query complexity levels"""
    SIMPLE = "simple"
    MEDIUM = "medium"
    COMPLEX = "complex"


@dataclass
class RoutingDecision:
    """Result of query routing analysis"""
    selected_model: ModelSelection
    complexity_score: float
    privacy_score: float
    requires_tools: bool
    recommended_tools: List[str]
    reasoning: str
    confidence: float


class ComplexityAnalyzer:
    """Analyzes query complexity to determine appropriate model"""
    
    def __init__(self):
        # Keywords that indicate complex reasoning needs
        self.complex_keywords = {
            'analyze', 'relationship', 'compare', 'evaluate', 'assess', 'determine',
            'complex', 'comprehensive', 'detailed', 'thorough', 'sophisticated',
            'trends', 'patterns', 'correlations', 'implications', 'factors',
            'multi-step', 'reasoning', 'logic', 'inference', 'deduction'
        }
        
        # Keywords that indicate medium complexity
        self.medium_keywords = {
            'calculate', 'estimate', 'predict', 'forecast', 'model', 'simulate',
            'process', 'workflow', 'procedure', 'method', 'approach',
            'research', 'investigate', 'examine', 'study', 'review'
        }
        
        # Simple query patterns
        self.simple_patterns = [
            r'^what is',
            r'^how much',
            r'^when did',
            r'^where is',
            r'^who is',
            r'^define',
            r'^explain',
            r'^list',
            r'^show me'
        ]
    
    def analyze_complexity(self, query: str) -> float:
        """
        Analyze query complexity and return score 0.0-1.0
        
        Args:
            query: Input query string
            
        Returns:
            Complexity score (0.0 = simple, 1.0 = highly complex)
        """
        query_lower = query.lower()
        words = set(query_lower.split())
        
        # Check for simple patterns first
        for pattern in self.simple_patterns:
            if re.match(pattern, query_lower):
                return 0.2
        
        # Count complexity indicators
        complex_score = len(words.intersection(self.complex_keywords)) * 0.15
        medium_score = len(words.intersection(self.medium_keywords)) * 0.1
        
        # Length-based complexity (longer queries often more complex)
        length_score = min(len(query.split()) / 50, 0.3)
        
        # Question complexity (multiple questions = more complex)
        question_marks = query.count('?')
        question_score = min(question_marks * 0.1, 0.2)
        
        # Sentence complexity (multiple sentences = more complex)
        sentence_count = len(re.split(r'[.!?]+', query))
        sentence_score = min((sentence_count - 1) * 0.1, 0.2)
        
        total_score = complex_score + medium_score + length_score + question_score + sentence_score
        
        return min(total_score, 1.0)


class ToolAnalyzer:
    """Determines if query requires specialized tools"""
    
    def __init__(self):
        self.tool_keywords = {
            'browser': {
                'search', 'find', 'lookup', 'research', 'investigate', 'current',
                'latest', 'recent', 'news', 'website', 'online', 'internet',
                'market data', 'property listings', 'real estate', 'zillow'
            },
            'python': {
                'calculate', 'compute', 'math', 'formula', 'equation', 'statistics',
                'average', 'median', 'sum', 'total', 'percentage', 'ratio',
                'cost', 'price', 'value', 'analysis', 'data processing'
            },
            'county': {
                'benton county', 'corvallis', 'albany', 'philomath', 'building code',
                'zoning', 'permit', 'assessment', 'property tax', 'regulations',
                'ordinance', 'county records', 'parcel', 'lot'
            }
        }
    
    def analyze_tool_needs(self, query: str) -> Dict[str, float]:
        """
        Analyze which tools might be needed for the query
        
        Args:
            query: Input query string
            
        Returns:
            Dictionary of tool names and confidence scores
        """
        query_lower = query.lower()
        words = set(query_lower.split())
        
        tool_scores = {}
        
        for tool_name, keywords in self.tool_keywords.items():
            # Check for keyword matches
            matches = words.intersection(keywords)
            
            # Check for phrase matches
            phrase_matches = 0
            for keyword in keywords:
                if ' ' in keyword and keyword in query_lower:
                    phrase_matches += 1
            
            # Calculate score
            keyword_score = len(matches) * 0.2
            phrase_score = phrase_matches * 0.3
            
            total_score = min(keyword_score + phrase_score, 1.0)
            
            if total_score > 0.1:
                tool_scores[tool_name] = total_score
        
        return tool_scores


class QueryRouter:
    """
    Smart query router for TerraFusion Hybrid LLM System
    
    Routes queries based on:
    1. Privacy requirements (sensitive data stays local)
    2. Complexity analysis (complex queries → gpt-oss)
    3. Tool requirements (tools → gpt-oss)
    4. Performance considerations
    """
    
    def __init__(self, config_path: Optional[str] = None):
        self.config = self._load_config(config_path)
        self.complexity_analyzer = ComplexityAnalyzer()
        self.tool_analyzer = ToolAnalyzer()
        
        # Statistics tracking
        self.routing_stats = {
            'total_queries': 0,
            'model_selections': {model.value: 0 for model in ModelSelection},
            'complexity_distribution': {'simple': 0, 'medium': 0, 'complex': 0},
            'privacy_routes': {'local': 0, 'gpt_oss': 0},
            'tool_usage': {'browser': 0, 'python': 0, 'county': 0}
        }
        
        logger.info("Query Router initialized")
    
    async def route_query(
        self,
        query: str,
        privacy_level: str = "public",
        context: Optional[Dict[str, Any]] = None
    ) -> RoutingDecision:
        """
        Route query to appropriate model based on analysis
        
        Args:
            query: Input query string
            privacy_level: Privacy classification (public, internal, confidential, restricted)
            context: Additional context for routing decisions
            
        Returns:
            RoutingDecision with selected model and metadata
        """
        self.routing_stats['total_queries'] += 1
        
        # Step 1: Privacy analysis
        privacy_score = self._calculate_privacy_score(privacy_level)
        
        # Step 2: Complexity analysis
        complexity_score = self.complexity_analyzer.analyze_complexity(query)
        complexity_level = self._get_complexity_level(complexity_score)
        
        # Step 3: Tool analysis
        tool_scores = self.tool_analyzer.analyze_tool_needs(query)
        requires_tools = any(score > 0.3 for score in tool_scores.values())
        recommended_tools = [
            tool for tool, score in tool_scores.items() 
            if score > 0.3
        ]
        
        # Step 4: Model selection logic
        selected_model = self._select_model(
            privacy_score=privacy_score,
            complexity_score=complexity_score,
            requires_tools=requires_tools,
            context=context
        )
        
        # Step 5: Generate reasoning
        reasoning = self._generate_reasoning(
            selected_model, privacy_score, complexity_score, 
            requires_tools, recommended_tools
        )
        
        # Update statistics
        self.routing_stats['model_selections'][selected_model.value] += 1
        self.routing_stats['complexity_distribution'][complexity_level.value] += 1
        
        if privacy_score > 0.7:
            self.routing_stats['privacy_routes']['local'] += 1
        else:
            self.routing_stats['privacy_routes']['gpt_oss'] += 1
        
        for tool in recommended_tools:
            self.routing_stats['tool_usage'][tool] += 1
        
        return RoutingDecision(
            selected_model=selected_model,
            complexity_score=complexity_score,
            privacy_score=privacy_score,
            requires_tools=requires_tools,
            recommended_tools=recommended_tools,
            reasoning=reasoning,
            confidence=0.85  # TODO: Implement proper confidence calculation
        )
    
    def _calculate_privacy_score(self, privacy_level: str) -> float:
        """Calculate privacy score based on classification"""
        privacy_scores = {
            'public': 0.0,
            'internal': 0.3,
            'confidential': 0.7,
            'restricted': 1.0
        }
        return privacy_scores.get(privacy_level.lower(), 0.0)
    
    def _get_complexity_level(self, complexity_score: float) -> QueryComplexity:
        """Convert complexity score to level"""
        thresholds = self.config['routing']['complexity_thresholds']
        
        if complexity_score <= thresholds['simple']:
            return QueryComplexity.SIMPLE
        elif complexity_score <= thresholds['medium']:
            return QueryComplexity.MEDIUM
        else:
            return QueryComplexity.COMPLEX
    
    def _select_model(
        self,
        privacy_score: float,
        complexity_score: float,
        requires_tools: bool,
        context: Optional[Dict[str, Any]] = None
    ) -> ModelSelection:
        """
        Select the best model based on analysis results
        
        Decision logic:
        1. If privacy_score > threshold → Local model
        2. If requires_tools → gpt-oss (tools need advanced models)
        3. If high complexity → gpt-oss-120b
        4. If medium complexity → gpt-oss-20b
        5. Otherwise → Local model
        """
        privacy_threshold = self.config['routing']['privacy_threshold']
        complexity_thresholds = self.config['routing']['complexity_thresholds']
        
        # Privacy first - sensitive data stays local
        if privacy_score >= privacy_threshold:
            # Choose best local model based on query type
            if context and 'code' in str(context).lower():
                return ModelSelection.OLLAMA_CODELLAMA
            else:
                return ModelSelection.OLLAMA_LLAMA2
        
        # Tools require gpt-oss models (more capable with tool integration)
        if requires_tools:
            if complexity_score > complexity_thresholds['medium']:
                return ModelSelection.GPT_OSS_120B
            else:
                return ModelSelection.GPT_OSS_20B
        
        # Complexity-based routing for non-sensitive queries
        if complexity_score > complexity_thresholds['medium']:
            return ModelSelection.GPT_OSS_120B
        elif complexity_score > complexity_thresholds['simple']:
            return ModelSelection.GPT_OSS_20B
        else:
            # Simple queries can stay local for speed
            return ModelSelection.OLLAMA_MISTRAL
    
    def _generate_reasoning(
        self,
        selected_model: ModelSelection,
        privacy_score: float,
        complexity_score: float,
        requires_tools: bool,
        recommended_tools: List[str]
    ) -> str:
        """Generate human-readable reasoning for model selection"""
        reasons = []
        
        # Privacy reasoning
        if privacy_score >= 0.7:
            reasons.append(f"Privacy-sensitive query (score: {privacy_score:.2f}) → Local model")
        
        # Complexity reasoning
        if complexity_score > 0.7:
            reasons.append(f"High complexity query (score: {complexity_score:.2f}) → Advanced reasoning model")
        elif complexity_score > 0.3:
            reasons.append(f"Medium complexity query (score: {complexity_score:.2f}) → Balanced model")
        else:
            reasons.append(f"Simple query (score: {complexity_score:.2f}) → Fast local model")
        
        # Tool reasoning
        if requires_tools:
            tools_str = ", ".join(recommended_tools)
            reasons.append(f"Requires tools ({tools_str}) → gpt-oss model")
        
        # Final model selection
        reasons.append(f"Selected: {selected_model.value}")
        
        return " | ".join(reasons)
    
    def _load_config(self, config_path: Optional[str]) -> Dict[str, Any]:
        """Load routing configuration"""
        if config_path and Path(config_path).exists():
            with open(config_path, 'r') as f:
                return yaml.safe_load(f)
        
        # Default configuration
        return {
            'routing': {
                'privacy_threshold': 0.7,
                'complexity_thresholds': {
                    'simple': 0.3,
                    'medium': 0.7,
                    'complex': 1.0
                }
            }
        }
    
    async def get_stats(self) -> Dict[str, Any]:
        """Get routing statistics"""
        return self.routing_stats.copy()
    
    def reset_stats(self):
        """Reset routing statistics"""
        self.routing_stats = {
            'total_queries': 0,
            'model_selections': {model.value: 0 for model in ModelSelection},
            'complexity_distribution': {'simple': 0, 'medium': 0, 'complex': 0},
            'privacy_routes': {'local': 0, 'gpt_oss': 0},
            'tool_usage': {'browser': 0, 'python': 0, 'county': 0}
        }


# Example usage and testing
if __name__ == "__main__":
    import asyncio
    
    async def test_routing():
        router = QueryRouter()
        
        test_queries = [
            # Simple queries (should go to local)
            ("What is Benton County?", "public"),
            ("How much does a house cost?", "public"),
            
            # Medium complexity (should go to gpt-oss-20b)
            ("Calculate the average property value in Corvallis", "public"),
            ("Research current building costs in Benton County", "public"),
            
            # Complex queries (should go to gpt-oss-120b)
            ("Analyze the complex relationship between property values, demographics, and economic trends in Benton County over the past decade", "public"),
            
            # Privacy-sensitive (should stay local)
            ("What is the assessed value of 123 Main St with SSN 123-45-6789?", "confidential"),
            
            # Tool-requiring queries
            ("Search for recent property sales in Corvallis and calculate the average price per square foot", "public"),
        ]
        
        for query, privacy_level in test_queries:
            print(f"\nQuery: {query}")
            print(f"Privacy: {privacy_level}")
            
            decision = await router.route_query(query, privacy_level)
            
            print(f"Model: {decision.selected_model.value}")
            print(f"Complexity: {decision.complexity_score:.2f}")
            print(f"Tools: {decision.recommended_tools}")
            print(f"Reasoning: {decision.reasoning}")
        
        # Print statistics
        stats = await router.get_stats()
        print(f"\nRouting Statistics:")
        print(f"Total queries: {stats['total_queries']}")
        print(f"Model usage: {stats['model_selections']}")
        print(f"Complexity distribution: {stats['complexity_distribution']}")
    
    asyncio.run(test_routing())
