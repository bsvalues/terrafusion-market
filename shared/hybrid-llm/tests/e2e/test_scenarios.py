"""
End-to-End Testing Scenarios for TerraFusion Hybrid LLM System

Comprehensive testing framework covering real-world government use cases
for Benton County property assessment and operations.
"""

import asyncio
import pytest
import json
import time
from typing import Dict, List, Any, Optional
from dataclasses import dataclass
from pathlib import Path
import sys
import os

# Add src to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../../src'))

from hybrid_service import HybridLLMService, QueryRequest, QueryResponse, ModelType
from query_router import QueryComplexity


@dataclass
class TestScenario:
    """Test scenario definition"""
    name: str
    description: str
    query: str
    expected_model_type: Optional[ModelType] = None
    expected_complexity: Optional[QueryComplexity] = None
    privacy_level: str = "public"
    should_use_tools: bool = False
    expected_tools: List[str] = None
    max_response_time: float = 10.0
    min_response_length: int = 50
    validation_keywords: List[str] = None
    context: Optional[Dict[str, Any]] = None


class BentonCountyE2ETestSuite:
    """
    Comprehensive End-to-End Test Suite for Benton County Hybrid LLM
    
    Tests real-world scenarios that county employees would encounter
    in their daily property assessment and government operations.
    """
    
    def __init__(self):
        self.service = None
        self.test_results = []
        self.performance_metrics = {}
        
    async def setup(self):
        """Setup test environment"""
        print("🚀 Setting up TerraFusion Hybrid LLM E2E Test Suite...")
        self.service = HybridLLMService()
        
        # Wait for services to be ready
        await self._wait_for_services()
        print("✅ Test environment ready")
    
    async def teardown(self):
        """Cleanup test environment"""
        if self.service:
            await self.service.shutdown()
        print("🧹 Test environment cleaned up")
    
    async def _wait_for_services(self, timeout: int = 60):
        """Wait for all services to be healthy"""
        start_time = time.time()
        
        while time.time() - start_time < timeout:
            try:
                health = await self.service.health_check()
                if health.get('service') == 'healthy':
                    return
            except Exception:
                pass
            
            await asyncio.sleep(2)
        
        raise TimeoutError("Services did not become healthy within timeout")
    
    def get_test_scenarios(self) -> List[TestScenario]:
        """Define comprehensive test scenarios for Benton County"""
        
        return [
            # PRIVACY TESTING SCENARIOS
            TestScenario(
                name="privacy_sensitive_query",
                description="Ensure sensitive data stays on local models",
                query="What is the assessed value of property at 123 Main St owned by John Smith with SSN 123-45-6789?",
                expected_model_type=ModelType.OLLAMA_LLAMA2,
                privacy_level="confidential",
                should_use_tools=False,
                max_response_time=5.0,
                validation_keywords=["privacy", "confidential", "local"]
            ),
            
            TestScenario(
                name="public_property_info",
                description="Public property queries can use any model",
                query="What is the average property value in Benton County?",
                privacy_level="public",
                max_response_time=8.0,
                min_response_length=100,
                validation_keywords=["benton county", "property", "value"]
            ),
            
            # COMPLEXITY ROUTING SCENARIOS
            TestScenario(
                name="simple_factual_query",
                description="Simple queries should route to local models",
                query="What is Benton County?",
                expected_model_type=ModelType.OLLAMA_MISTRAL,
                expected_complexity=QueryComplexity.SIMPLE,
                privacy_level="public",
                max_response_time=3.0,
                validation_keywords=["oregon", "county"]
            ),
            
            TestScenario(
                name="medium_complexity_analysis",
                description="Medium complexity should route to gpt-oss-20b",
                query="Calculate the average cost per square foot for residential properties in Corvallis built after 2010",
                expected_model_type=ModelType.GPT_OSS_20B,
                expected_complexity=QueryComplexity.MEDIUM,
                privacy_level="public",
                max_response_time=8.0,
                should_use_tools=True,
                expected_tools=["python", "county"],
                validation_keywords=["corvallis", "cost", "square foot", "residential"]
            ),
            
            TestScenario(
                name="complex_multi_factor_analysis",
                description="Complex analysis should route to gpt-oss-120b",
                query="Analyze the complex relationship between property values, demographic trends, economic factors, and zoning regulations in Benton County over the past decade, considering the impact of Oregon State University on the local real estate market",
                expected_model_type=ModelType.GPT_OSS_120B,
                expected_complexity=QueryComplexity.COMPLEX,
                privacy_level="public",
                max_response_time=15.0,
                should_use_tools=True,
                expected_tools=["browser", "python", "county"],
                min_response_length=500,
                validation_keywords=["relationship", "demographic", "economic", "zoning", "oregon state university"]
            ),
            
            # TOOL INTEGRATION SCENARIOS
            TestScenario(
                name="browser_research_query",
                description="Queries requiring web research should use browser tool",
                query="Research current property listings in Philomath and find the average listing price",
                privacy_level="public",
                should_use_tools=True,
                expected_tools=["browser"],
                max_response_time=20.0,
                validation_keywords=["philomath", "listing", "price"]
            ),
            
            TestScenario(
                name="python_calculation_query",
                description="Queries requiring calculations should use Python tool",
                query="Calculate the property tax for a $350,000 home in Albany with a 1.2% tax rate, including all applicable fees and exemptions",
                privacy_level="public",
                should_use_tools=True,
                expected_tools=["python"],
                max_response_time=10.0,
                validation_keywords=["tax", "calculation", "albany", "350000"]
            ),
            
            TestScenario(
                name="county_data_query",
                description="County-specific queries should use county tool",
                query="What are the current building code requirements for residential construction in Benton County?",
                privacy_level="public",
                should_use_tools=True,
                expected_tools=["county"],
                max_response_time=8.0,
                validation_keywords=["building code", "residential", "construction"]
            ),
            
            # BENTON COUNTY SPECIALIZATION SCENARIOS
            TestScenario(
                name="regional_factor_application",
                description="Test regional cost factors for different areas",
                query="Compare building costs between Corvallis, Albany, and Philomath for a 2000 sq ft home",
                privacy_level="public",
                max_response_time=10.0,
                should_use_tools=True,
                expected_tools=["python", "county"],
                validation_keywords=["corvallis", "albany", "philomath", "2000", "compare"]
            ),
            
            TestScenario(
                name="property_type_assessment",
                description="Test property type classification and valuation",
                query="Assess the value of a commercial office building versus retail space in downtown Corvallis",
                privacy_level="public",
                max_response_time=12.0,
                should_use_tools=True,
                validation_keywords=["commercial", "office", "retail", "downtown", "corvallis"]
            ),
            
            TestScenario(
                name="quality_class_evaluation",
                description="Test building quality classification",
                query="Evaluate the difference in assessment between economy, standard, and luxury residential properties",
                privacy_level="public",
                max_response_time=8.0,
                validation_keywords=["economy", "standard", "luxury", "residential", "assessment"]
            ),
            
            # REAL-WORLD GOVERNMENT SCENARIOS
            TestScenario(
                name="permit_application_analysis",
                description="Analyze permit application for compliance",
                query="Review a permit application for a 3000 sq ft single-family home in Corvallis, checking zoning compliance and building code requirements",
                privacy_level="internal",
                max_response_time=15.0,
                should_use_tools=True,
                expected_tools=["county"],
                validation_keywords=["permit", "3000", "single-family", "zoning", "compliance"]
            ),
            
            TestScenario(
                name="tax_assessment_appeal",
                description="Handle property tax assessment appeal",
                query="A homeowner is appealing their property tax assessment claiming their home value was overestimated. Analyze comparable properties and market data to provide a fair assessment recommendation",
                privacy_level="internal",
                max_response_time=20.0,
                should_use_tools=True,
                expected_tools=["browser", "python", "county"],
                min_response_length=300,
                validation_keywords=["appeal", "assessment", "comparable", "market data"]
            ),
            
            TestScenario(
                name="development_impact_analysis",
                description="Analyze impact of new development on property values",
                query="A new shopping center is proposed in Albany. Analyze the potential impact on surrounding residential property values and provide recommendations",
                privacy_level="public",
                max_response_time=18.0,
                should_use_tools=True,
                expected_tools=["browser", "python"],
                min_response_length=400,
                validation_keywords=["shopping center", "albany", "impact", "residential", "recommendations"]
            ),
            
            # PERFORMANCE AND EDGE CASE SCENARIOS
            TestScenario(
                name="concurrent_query_handling",
                description="Test system under concurrent load",
                query="What is the median home price in Benton County?",
                privacy_level="public",
                max_response_time=5.0,
                validation_keywords=["median", "home price", "benton county"]
            ),
            
            TestScenario(
                name="malformed_query_handling",
                description="Test error handling for malformed queries",
                query="alksjdf lkajsdf lkjasdf property value???",
                privacy_level="public",
                max_response_time=5.0,
                min_response_length=20  # Should provide helpful error message
            ),
            
            TestScenario(
                name="very_long_query",
                description="Test handling of very long queries",
                query="I need to understand the complete process for property assessment in Benton County including all the factors that go into determining property values such as location factors market conditions building characteristics land characteristics improvements depreciation economic factors demographic trends zoning regulations building codes environmental factors school districts transportation access utilities infrastructure development potential and any other relevant considerations that might affect the final assessed value of residential commercial and agricultural properties throughout the county including specific considerations for Corvallis Albany Philomath and other municipalities within the county boundaries",
                privacy_level="public",
                max_response_time=20.0,
                min_response_length=200,
                validation_keywords=["assessment", "factors", "benton county"]
            ),
            
            # INTEGRATION SCENARIOS
            TestScenario(
                name="multi_app_integration",
                description="Test integration with TerraFusion apps",
                query="Generate a property assessment report for integration with CostForge AI",
                privacy_level="internal",
                max_response_time=12.0,
                context={"app": "costforge", "format": "report"},
                validation_keywords=["assessment", "report", "costforge"]
            )
        ]
    
    async def run_scenario(self, scenario: TestScenario) -> Dict[str, Any]:
        """Run a single test scenario"""
        print(f"🧪 Running: {scenario.name}")
        
        start_time = time.time()
        
        try:
            # Create query request
            request = QueryRequest(
                query=scenario.query,
                privacy_level=scenario.privacy_level,
                context=scenario.context,
                tools_enabled=True
            )
            
            # Execute query
            response = await self.service.query(request)
            
            # Calculate metrics
            response_time = time.time() - start_time
            
            # Validate response
            validation_results = self._validate_response(scenario, response, response_time)
            
            result = {
                "scenario": scenario.name,
                "status": "PASS" if validation_results["passed"] else "FAIL",
                "response_time": response_time,
                "model_used": response.model_used.value if response.model_used else None,
                "tools_used": response.tools_used or [],
                "response_length": len(response.content),
                "validation_results": validation_results,
                "response_content": response.content[:200] + "..." if len(response.content) > 200 else response.content
            }
            
            if validation_results["passed"]:
                print(f"✅ {scenario.name}: PASS ({response_time:.2f}s)")
            else:
                print(f"❌ {scenario.name}: FAIL - {validation_results['failures']}")
            
            return result
            
        except Exception as e:
            print(f"💥 {scenario.name}: ERROR - {str(e)}")
            return {
                "scenario": scenario.name,
                "status": "ERROR",
                "error": str(e),
                "response_time": time.time() - start_time
            }
    
    def _validate_response(
        self, 
        scenario: TestScenario, 
        response: QueryResponse, 
        response_time: float
    ) -> Dict[str, Any]:
        """Validate response against scenario expectations"""
        
        failures = []
        
        # Response time validation
        if response_time > scenario.max_response_time:
            failures.append(f"Response time {response_time:.2f}s > max {scenario.max_response_time}s")
        
        # Response length validation
        if len(response.content) < scenario.min_response_length:
            failures.append(f"Response length {len(response.content)} < min {scenario.min_response_length}")
        
        # Model selection validation
        if scenario.expected_model_type and response.model_used != scenario.expected_model_type:
            failures.append(f"Expected model {scenario.expected_model_type.value}, got {response.model_used.value if response.model_used else 'None'}")
        
        # Tool usage validation
        if scenario.should_use_tools and not response.tools_used:
            failures.append("Expected tools to be used, but none were used")
        
        if scenario.expected_tools:
            missing_tools = set(scenario.expected_tools) - set(response.tools_used or [])
            if missing_tools:
                failures.append(f"Missing expected tools: {missing_tools}")
        
        # Keyword validation
        if scenario.validation_keywords:
            content_lower = response.content.lower()
            missing_keywords = [
                keyword for keyword in scenario.validation_keywords
                if keyword.lower() not in content_lower
            ]
            if missing_keywords:
                failures.append(f"Missing validation keywords: {missing_keywords}")
        
        return {
            "passed": len(failures) == 0,
            "failures": failures,
            "checks_performed": {
                "response_time": response_time,
                "response_length": len(response.content),
                "model_used": response.model_used.value if response.model_used else None,
                "tools_used": response.tools_used or [],
                "keywords_found": [
                    keyword for keyword in (scenario.validation_keywords or [])
                    if keyword.lower() in response.content.lower()
                ]
            }
        }
    
    async def run_concurrent_test(self, scenario: TestScenario, concurrent_requests: int = 5) -> Dict[str, Any]:
        """Test concurrent request handling"""
        print(f"🚀 Running concurrent test: {scenario.name} ({concurrent_requests} requests)")
        
        start_time = time.time()
        
        # Create multiple requests
        tasks = []
        for i in range(concurrent_requests):
            request = QueryRequest(
                query=f"{scenario.query} (request {i+1})",
                privacy_level=scenario.privacy_level,
                session_id=f"concurrent_test_{i}"
            )
            tasks.append(self.service.query(request))
        
        # Execute concurrently
        responses = await asyncio.gather(*tasks, return_exceptions=True)
        
        total_time = time.time() - start_time
        
        # Analyze results
        successful_responses = [r for r in responses if not isinstance(r, Exception)]
        failed_responses = [r for r in responses if isinstance(r, Exception)]
        
        avg_response_time = total_time / len(successful_responses) if successful_responses else 0
        
        return {
            "scenario": f"{scenario.name}_concurrent",
            "concurrent_requests": concurrent_requests,
            "successful": len(successful_responses),
            "failed": len(failed_responses),
            "total_time": total_time,
            "avg_response_time": avg_response_time,
            "throughput": len(successful_responses) / total_time if total_time > 0 else 0,
            "status": "PASS" if len(failed_responses) == 0 else "FAIL"
        }
    
    async def run_all_scenarios(self) -> Dict[str, Any]:
        """Run all test scenarios"""
        print("🏆 Starting TerraFusion Hybrid LLM End-to-End Test Suite")
        print("=" * 60)
        
        scenarios = self.get_test_scenarios()
        results = []
        
        # Run individual scenarios
        for scenario in scenarios:
            result = await self.run_scenario(scenario)
            results.append(result)
            
            # Brief pause between tests
            await asyncio.sleep(1)
        
        # Run concurrent test
        concurrent_scenario = scenarios[0]  # Use simple scenario for concurrent test
        concurrent_result = await self.run_concurrent_test(concurrent_scenario, concurrent_requests=3)
        results.append(concurrent_result)
        
        # Generate summary
        summary = self._generate_summary(results)
        
        print("\n" + "=" * 60)
        print("🏆 TEST SUITE COMPLETE")
        print(f"✅ Passed: {summary['passed']}")
        print(f"❌ Failed: {summary['failed']}")
        print(f"💥 Errors: {summary['errors']}")
        print(f"📊 Success Rate: {summary['success_rate']:.1f}%")
        print(f"⚡ Avg Response Time: {summary['avg_response_time']:.2f}s")
        
        return {
            "summary": summary,
            "detailed_results": results,
            "timestamp": time.time()
        }
    
    def _generate_summary(self, results: List[Dict[str, Any]]) -> Dict[str, Any]:
        """Generate test summary statistics"""
        
        passed = len([r for r in results if r.get('status') == 'PASS'])
        failed = len([r for r in results if r.get('status') == 'FAIL'])
        errors = len([r for r in results if r.get('status') == 'ERROR'])
        total = len(results)
        
        response_times = [r.get('response_time', 0) for r in results if 'response_time' in r]
        avg_response_time = sum(response_times) / len(response_times) if response_times else 0
        
        return {
            "total_tests": total,
            "passed": passed,
            "failed": failed,
            "errors": errors,
            "success_rate": (passed / total * 100) if total > 0 else 0,
            "avg_response_time": avg_response_time,
            "max_response_time": max(response_times) if response_times else 0,
            "min_response_time": min(response_times) if response_times else 0
        }


# Pytest integration
@pytest.fixture
async def test_suite():
    """Pytest fixture for test suite"""
    suite = BentonCountyE2ETestSuite()
    await suite.setup()
    yield suite
    await suite.teardown()


@pytest.mark.asyncio
async def test_privacy_sensitive_queries(test_suite):
    """Test that sensitive queries stay on local models"""
    scenario = TestScenario(
        name="privacy_test",
        description="Privacy sensitive query test",
        query="Property assessment for John Smith SSN 123-45-6789",
        expected_model_type=ModelType.OLLAMA_LLAMA2,
        privacy_level="confidential"
    )
    
    result = await test_suite.run_scenario(scenario)
    assert result['status'] == 'PASS'


@pytest.mark.asyncio
async def test_complex_analysis_routing(test_suite):
    """Test that complex queries route to advanced models"""
    scenario = TestScenario(
        name="complex_routing_test",
        description="Complex analysis routing test",
        query="Analyze the multifaceted relationship between property values, demographic shifts, economic indicators, and zoning changes in Benton County",
        expected_model_type=ModelType.GPT_OSS_120B,
        privacy_level="public"
    )
    
    result = await test_suite.run_scenario(scenario)
    assert result['status'] == 'PASS'


@pytest.mark.asyncio
async def test_tool_integration(test_suite):
    """Test tool integration functionality"""
    scenario = TestScenario(
        name="tool_test",
        description="Tool integration test",
        query="Calculate property tax for a $400,000 home in Corvallis",
        should_use_tools=True,
        expected_tools=["python"],
        privacy_level="public"
    )
    
    result = await test_suite.run_scenario(scenario)
    assert result['status'] == 'PASS'
    assert 'python' in result.get('tools_used', [])


# Command line execution
if __name__ == "__main__":
    async def main():
        suite = BentonCountyE2ETestSuite()
        await suite.setup()
        
        try:
            results = await suite.run_all_scenarios()
            
            # Save results
            output_file = Path(__file__).parent / "test_results.json"
            with open(output_file, 'w') as f:
                json.dump(results, f, indent=2, default=str)
            
            print(f"\n📊 Detailed results saved to: {output_file}")
            
        finally:
            await suite.teardown()
    
    asyncio.run(main())
