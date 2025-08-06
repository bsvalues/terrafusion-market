"""
Integration End-to-End Tests for TerraFusion Hybrid LLM System

Tests integration with all 14 TerraFusion applications and validates
real-world workflows for Benton County government operations.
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

from hybrid_service import HybridLLMService, QueryRequest


@dataclass
class IntegrationTestCase:
    """Integration test case definition"""
    name: str
    description: str
    app_context: str
    workflow_steps: List[Dict[str, Any]]
    expected_outcomes: List[str]
    validation_criteria: Dict[str, Any]


class TerraFusionIntegrationTestSuite:
    """
    Integration test suite for TerraFusion Hybrid LLM with all 14 applications
    
    Tests real-world government workflows and cross-application integration
    scenarios that Benton County staff would encounter.
    """
    
    def __init__(self):
        self.service = None
        self.integration_results = []
        
    async def setup(self):
        """Setup integration test environment"""
        print("🏛️ Setting up TerraFusion Integration Test Suite...")
        self.service = HybridLLMService()
        print("✅ Integration test environment ready")
    
    async def teardown(self):
        """Cleanup test environment"""
        if self.service:
            await self.service.shutdown()
        print("🧹 Integration test environment cleaned up")
    
    def get_integration_test_cases(self) -> List[IntegrationTestCase]:
        """Define integration test cases for all 14 TerraFusion applications"""
        
        return [
            # 1. TERRA AGENT INTEGRATION
            IntegrationTestCase(
                name="terra_agent_property_analysis",
                description="TerraAgent requests property analysis with AI assistance",
                app_context="terra_agent",
                workflow_steps=[
                    {
                        "step": "agent_query",
                        "query": "Analyze property at 123 Oak Street for potential development opportunities",
                        "context": {"app": "terra_agent", "agent_type": "property_analyzer"}
                    },
                    {
                        "step": "follow_up",
                        "query": "What zoning restrictions apply to this property?",
                        "context": {"app": "terra_agent", "previous_analysis": True}
                    }
                ],
                expected_outcomes=["property_analysis", "zoning_information"],
                validation_criteria={
                    "contains_development_analysis": True,
                    "includes_zoning_data": True,
                    "uses_county_tools": True
                }
            ),
            
            # 2. TERRA FLOW INTEGRATION
            IntegrationTestCase(
                name="terra_flow_workflow_optimization",
                description="TerraFlow optimizes assessment workflow with AI insights",
                app_context="terra_flow",
                workflow_steps=[
                    {
                        "step": "workflow_analysis",
                        "query": "Optimize the property assessment workflow for residential properties under $500K",
                        "context": {"app": "terra_flow", "workflow_type": "assessment"}
                    },
                    {
                        "step": "efficiency_recommendations",
                        "query": "Suggest automation opportunities in this workflow",
                        "context": {"app": "terra_flow", "focus": "automation"}
                    }
                ],
                expected_outcomes=["workflow_optimization", "automation_suggestions"],
                validation_criteria={
                    "provides_workflow_steps": True,
                    "suggests_improvements": True,
                    "considers_efficiency": True
                }
            ),
            
            # 3. WEB AUDIT TRACKER INTEGRATION
            IntegrationTestCase(
                name="web_audit_compliance_check",
                description="Web Audit Tracker validates compliance with AI analysis",
                app_context="web_audit_tracker",
                workflow_steps=[
                    {
                        "step": "compliance_analysis",
                        "query": "Analyze property assessment records for compliance with Oregon state regulations",
                        "context": {"app": "web_audit_tracker", "audit_type": "compliance"}
                    },
                    {
                        "step": "risk_assessment",
                        "query": "Identify potential compliance risks in our assessment procedures",
                        "context": {"app": "web_audit_tracker", "focus": "risk_analysis"}
                    }
                ],
                expected_outcomes=["compliance_report", "risk_identification"],
                validation_criteria={
                    "addresses_regulations": True,
                    "identifies_risks": True,
                    "provides_recommendations": True
                }
            ),
            
            # 4. TERRA LEVY INTEGRATION
            IntegrationTestCase(
                name="terra_levy_tax_calculation",
                description="TerraLevy calculates property taxes with AI assistance",
                app_context="terra_levy",
                workflow_steps=[
                    {
                        "step": "tax_calculation",
                        "query": "Calculate property tax for a $450,000 residential property in Corvallis with standard exemptions",
                        "context": {"app": "terra_levy", "property_value": 450000, "location": "corvallis"}
                    },
                    {
                        "step": "exemption_analysis",
                        "query": "What additional exemptions might this property qualify for?",
                        "context": {"app": "terra_levy", "analysis_type": "exemptions"}
                    }
                ],
                expected_outcomes=["tax_calculation", "exemption_analysis"],
                validation_criteria={
                    "calculates_tax_amount": True,
                    "uses_python_tool": True,
                    "considers_location_factors": True
                }
            ),
            
            # 5. TERRA MINER INTEGRATION
            IntegrationTestCase(
                name="terra_miner_data_analysis",
                description="TerraMiner analyzes property data patterns with AI insights",
                app_context="terra_miner",
                workflow_steps=[
                    {
                        "step": "data_mining",
                        "query": "Mine property sales data to identify market trends in Benton County over the past 2 years",
                        "context": {"app": "terra_miner", "analysis_type": "trend_analysis", "timeframe": "2_years"}
                    },
                    {
                        "step": "pattern_recognition",
                        "query": "Identify unusual patterns or outliers in the property assessment data",
                        "context": {"app": "terra_miner", "focus": "anomaly_detection"}
                    }
                ],
                expected_outcomes=["trend_analysis", "anomaly_detection"],
                validation_criteria={
                    "analyzes_trends": True,
                    "identifies_patterns": True,
                    "uses_complex_analysis": True
                }
            ),
            
            # 6. TERRA FUSION SYNC INTEGRATION
            IntegrationTestCase(
                name="terra_fusion_sync_data_integration",
                description="TerraFusionSync synchronizes data with AI validation",
                app_context="terra_fusion_sync",
                workflow_steps=[
                    {
                        "step": "data_validation",
                        "query": "Validate property data consistency across PACS, CIAPS, and ArcGIS systems",
                        "context": {"app": "terra_fusion_sync", "validation_type": "cross_system"}
                    },
                    {
                        "step": "conflict_resolution",
                        "query": "Resolve data conflicts between different property information systems",
                        "context": {"app": "terra_fusion_sync", "focus": "conflict_resolution"}
                    }
                ],
                expected_outcomes=["data_validation", "conflict_resolution"],
                validation_criteria={
                    "validates_data_consistency": True,
                    "provides_resolution_strategy": True,
                    "considers_multiple_systems": True
                }
            ),
            
            # 7. GISPRO INTEGRATION
            IntegrationTestCase(
                name="gispro_spatial_analysis",
                description="GISPro performs spatial analysis with AI enhancement",
                app_context="gispro",
                workflow_steps=[
                    {
                        "step": "spatial_analysis",
                        "query": "Analyze spatial relationships between property values and proximity to Oregon State University",
                        "context": {"app": "gispro", "analysis_type": "spatial_correlation"}
                    },
                    {
                        "step": "geographic_insights",
                        "query": "Identify geographic factors that influence property assessments in Benton County",
                        "context": {"app": "gispro", "focus": "geographic_factors"}
                    }
                ],
                expected_outcomes=["spatial_analysis", "geographic_insights"],
                validation_criteria={
                    "performs_spatial_analysis": True,
                    "considers_geographic_factors": True,
                    "uses_complex_reasoning": True
                }
            ),
            
            # 8. COSTFORGE AI INTEGRATION
            IntegrationTestCase(
                name="costforge_ai_cost_estimation",
                description="CostForge AI estimates construction costs with hybrid LLM",
                app_context="costforge_ai",
                workflow_steps=[
                    {
                        "step": "cost_estimation",
                        "query": "Estimate construction costs for a 2500 sq ft single-family home in Albany with premium finishes",
                        "context": {"app": "costforge_ai", "property_type": "residential", "location": "albany"}
                    },
                    {
                        "step": "cost_breakdown",
                        "query": "Provide detailed cost breakdown by construction phase and materials",
                        "context": {"app": "costforge_ai", "detail_level": "comprehensive"}
                    }
                ],
                expected_outcomes=["cost_estimation", "detailed_breakdown"],
                validation_criteria={
                    "provides_cost_estimate": True,
                    "includes_detailed_breakdown": True,
                    "uses_calculation_tools": True
                }
            ),
            
            # 9. PROPERTY WORKBENCH INTEGRATION
            IntegrationTestCase(
                name="property_workbench_comprehensive_analysis",
                description="Property Workbench performs comprehensive property analysis",
                app_context="property_workbench",
                workflow_steps=[
                    {
                        "step": "comprehensive_analysis",
                        "query": "Perform comprehensive property analysis for 456 Elm Street including market value, assessment factors, and improvement recommendations",
                        "context": {"app": "property_workbench", "analysis_type": "comprehensive"}
                    },
                    {
                        "step": "improvement_recommendations",
                        "query": "Recommend property improvements that would optimize assessment value",
                        "context": {"app": "property_workbench", "focus": "optimization"}
                    }
                ],
                expected_outcomes=["comprehensive_analysis", "improvement_recommendations"],
                validation_criteria={
                    "comprehensive_analysis": True,
                    "provides_recommendations": True,
                    "considers_multiple_factors": True
                }
            ),
            
            # 10. TERRA INSIGHT INTEGRATION
            IntegrationTestCase(
                name="terra_insight_predictive_analysis",
                description="TerraInsight provides predictive insights with AI analysis",
                app_context="terra_insight",
                workflow_steps=[
                    {
                        "step": "predictive_modeling",
                        "query": "Predict property value trends in Benton County for the next 3 years based on current market data",
                        "context": {"app": "terra_insight", "prediction_type": "value_trends", "timeframe": "3_years"}
                    },
                    {
                        "step": "insight_generation",
                        "query": "Generate insights on factors that will most influence future property values",
                        "context": {"app": "terra_insight", "focus": "influencing_factors"}
                    }
                ],
                expected_outcomes=["predictive_analysis", "market_insights"],
                validation_criteria={
                    "provides_predictions": True,
                    "identifies_key_factors": True,
                    "uses_advanced_analysis": True
                }
            ),
            
            # 11. TERRA FUSION DASHBOARD INTEGRATION
            IntegrationTestCase(
                name="dashboard_analytics_integration",
                description="Dashboard displays AI-powered analytics and insights",
                app_context="terra_fusion_dashboard",
                workflow_steps=[
                    {
                        "step": "dashboard_metrics",
                        "query": "Generate key performance indicators for property assessment operations",
                        "context": {"app": "dashboard", "metric_type": "kpi"}
                    },
                    {
                        "step": "trend_visualization",
                        "query": "Create trend analysis for dashboard visualization of property market changes",
                        "context": {"app": "dashboard", "visualization_type": "trends"}
                    }
                ],
                expected_outcomes=["kpi_generation", "trend_analysis"],
                validation_criteria={
                    "generates_metrics": True,
                    "suitable_for_visualization": True,
                    "actionable_insights": True
                }
            ),
            
            # 12. TERRA FUSION ASSESSOR INTEGRATION
            IntegrationTestCase(
                name="assessor_workflow_integration",
                description="Assessor app integrates AI for enhanced property assessments",
                app_context="terra_fusion_assessor",
                workflow_steps=[
                    {
                        "step": "assessment_assistance",
                        "query": "Assist with property assessment for commercial office building considering all relevant factors",
                        "context": {"app": "assessor", "property_type": "commercial_office"}
                    },
                    {
                        "step": "assessment_validation",
                        "query": "Validate assessment against comparable properties and market standards",
                        "context": {"app": "assessor", "validation_type": "comparables"}
                    }
                ],
                expected_outcomes=["assessment_assistance", "validation_report"],
                validation_criteria={
                    "assists_assessment": True,
                    "validates_against_comparables": True,
                    "considers_all_factors": True
                }
            ),
            
            # 13. MARKETPLACE INTEGRATION
            IntegrationTestCase(
                name="marketplace_system_coordination",
                description="Marketplace coordinates AI services across all applications",
                app_context="marketplace",
                workflow_steps=[
                    {
                        "step": "service_coordination",
                        "query": "Coordinate AI services for a complex multi-application property assessment workflow",
                        "context": {"app": "marketplace", "coordination_type": "multi_app"}
                    },
                    {
                        "step": "resource_optimization",
                        "query": "Optimize AI resource allocation across TerraFusion applications",
                        "context": {"app": "marketplace", "focus": "resource_optimization"}
                    }
                ],
                expected_outcomes=["service_coordination", "resource_optimization"],
                validation_criteria={
                    "coordinates_services": True,
                    "optimizes_resources": True,
                    "manages_complexity": True
                }
            ),
            
            # 14. TERRA COLLECTIONS INTEGRATION
            IntegrationTestCase(
                name="collections_data_management",
                description="TerraCollections manages property data with AI insights",
                app_context="terra_collections",
                workflow_steps=[
                    {
                        "step": "data_organization",
                        "query": "Organize and categorize property assessment data for efficient retrieval and analysis",
                        "context": {"app": "collections", "organization_type": "assessment_data"}
                    },
                    {
                        "step": "data_insights",
                        "query": "Extract insights from property data collections to improve assessment accuracy",
                        "context": {"app": "collections", "focus": "accuracy_improvement"}
                    }
                ],
                expected_outcomes=["data_organization", "insight_extraction"],
                validation_criteria={
                    "organizes_data_effectively": True,
                    "extracts_meaningful_insights": True,
                    "improves_accuracy": True
                }
            ),
            
            # CROSS-APPLICATION WORKFLOW TESTS
            IntegrationTestCase(
                name="cross_app_property_assessment_workflow",
                description="Complete property assessment workflow across multiple apps",
                app_context="multi_app",
                workflow_steps=[
                    {
                        "step": "initial_analysis",
                        "query": "Begin comprehensive property assessment for 789 Pine Street using TerraAgent analysis",
                        "context": {"app": "terra_agent", "workflow": "comprehensive_assessment"}
                    },
                    {
                        "step": "cost_estimation",
                        "query": "Estimate replacement costs using CostForge AI for insurance and assessment purposes",
                        "context": {"app": "costforge_ai", "workflow": "comprehensive_assessment"}
                    },
                    {
                        "step": "tax_calculation",
                        "query": "Calculate property taxes using TerraLevy based on the assessed value",
                        "context": {"app": "terra_levy", "workflow": "comprehensive_assessment"}
                    },
                    {
                        "step": "final_validation",
                        "query": "Validate complete assessment using Property Workbench analysis",
                        "context": {"app": "property_workbench", "workflow": "comprehensive_assessment"}
                    }
                ],
                expected_outcomes=["complete_assessment", "cross_app_coordination"],
                validation_criteria={
                    "completes_full_workflow": True,
                    "maintains_context_across_apps": True,
                    "provides_comprehensive_result": True
                }
            )
        ]
    
    async def run_integration_test(self, test_case: IntegrationTestCase) -> Dict[str, Any]:
        """Run a single integration test case"""
        print(f"🧪 Running integration test: {test_case.name}")
        
        start_time = time.time()
        results = []
        context_data = {}
        
        try:
            for i, step in enumerate(test_case.workflow_steps):
                step_start = time.time()
                
                # Merge context data from previous steps
                merged_context = {**step.get("context", {}), **context_data}
                
                # Create query request
                request = QueryRequest(
                    query=step["query"],
                    context=merged_context,
                    session_id=f"{test_case.name}_session"
                )
                
                # Execute query
                response = await self.service.query(request)
                step_time = time.time() - step_start
                
                step_result = {
                    "step_name": step["step"],
                    "query": step["query"],
                    "response_time": step_time,
                    "model_used": response.model_used.value if response.model_used else None,
                    "tools_used": response.tools_used or [],
                    "response_length": len(response.content),
                    "response_content": response.content[:300] + "..." if len(response.content) > 300 else response.content
                }
                
                results.append(step_result)
                
                # Update context for next step
                context_data[f"step_{i}_result"] = response.content[:200]  # Keep context manageable
                
                print(f"   ✅ Step {i+1}: {step['step']} ({step_time:.2f}s)")
        
        except Exception as e:
            print(f"   ❌ Error in step: {str(e)}")
            return {
                "test_name": test_case.name,
                "status": "ERROR",
                "error": str(e),
                "total_time": time.time() - start_time,
                "completed_steps": len(results)
            }
        
        # Validate results
        validation_results = self._validate_integration_results(test_case, results)
        total_time = time.time() - start_time
        
        test_result = {
            "test_name": test_case.name,
            "status": "PASS" if validation_results["passed"] else "FAIL",
            "total_time": total_time,
            "completed_steps": len(results),
            "step_results": results,
            "validation": validation_results,
            "app_context": test_case.app_context
        }
        
        status_emoji = "✅" if validation_results["passed"] else "❌"
        print(f"{status_emoji} {test_case.name}: {test_result['status']} ({total_time:.2f}s)")
        
        return test_result
    
    def _validate_integration_results(
        self, 
        test_case: IntegrationTestCase, 
        results: List[Dict[str, Any]]
    ) -> Dict[str, Any]:
        """Validate integration test results against criteria"""
        
        failures = []
        validations_passed = 0
        total_validations = len(test_case.validation_criteria)
        
        # Combine all response content for validation
        all_content = " ".join([r["response_content"] for r in results]).lower()
        
        # Check each validation criterion
        for criterion, expected in test_case.validation_criteria.items():
            if criterion == "contains_development_analysis":
                if expected and ("development" in all_content or "analysis" in all_content):
                    validations_passed += 1
                elif expected:
                    failures.append("Missing development analysis")
            
            elif criterion == "includes_zoning_data":
                if expected and "zoning" in all_content:
                    validations_passed += 1
                elif expected:
                    failures.append("Missing zoning information")
            
            elif criterion == "uses_county_tools":
                tools_used = [tool for result in results for tool in result.get("tools_used", [])]
                if expected and "county" in tools_used:
                    validations_passed += 1
                elif expected:
                    failures.append("County tools not used")
            
            elif criterion == "uses_python_tool":
                tools_used = [tool for result in results for tool in result.get("tools_used", [])]
                if expected and "python" in tools_used:
                    validations_passed += 1
                elif expected:
                    failures.append("Python tool not used")
            
            elif criterion == "uses_complex_analysis":
                models_used = [r.get("model_used", "") for r in results]
                if expected and any("120b" in model for model in models_used):
                    validations_passed += 1
                elif expected:
                    failures.append("Complex analysis model not used")
            
            elif criterion == "completes_full_workflow":
                if expected and len(results) == len(test_case.workflow_steps):
                    validations_passed += 1
                elif expected:
                    failures.append("Workflow not completed")
            
            else:
                # Generic content-based validation
                criterion_keyword = criterion.replace("_", " ").replace("provides", "").replace("includes", "").strip()
                if expected and criterion_keyword in all_content:
                    validations_passed += 1
                elif expected:
                    failures.append(f"Missing: {criterion_keyword}")
        
        return {
            "passed": len(failures) == 0,
            "failures": failures,
            "validations_passed": validations_passed,
            "total_validations": total_validations,
            "success_rate": (validations_passed / total_validations * 100) if total_validations > 0 else 0
        }
    
    async def run_all_integration_tests(self) -> Dict[str, Any]:
        """Run all integration tests"""
        print("🏛️ Starting TerraFusion Integration Test Suite")
        print("=" * 70)
        
        test_cases = self.get_integration_test_cases()
        results = []
        
        for test_case in test_cases:
            result = await self.run_integration_test(test_case)
            results.append(result)
            
            # Brief pause between tests
            await asyncio.sleep(1)
        
        # Generate summary
        summary = self._generate_integration_summary(results)
        
        print("\n" + "=" * 70)
        print("🏛️ INTEGRATION TEST SUITE COMPLETE")
        print(f"✅ Passed: {summary['passed']}")
        print(f"❌ Failed: {summary['failed']}")
        print(f"💥 Errors: {summary['errors']}")
        print(f"📊 Success Rate: {summary['success_rate']:.1f}%")
        print(f"🏆 Integration Grade: {summary['grade']}")
        
        return {
            "summary": summary,
            "detailed_results": results,
            "timestamp": time.time()
        }
    
    def _generate_integration_summary(self, results: List[Dict[str, Any]]) -> Dict[str, Any]:
        """Generate integration test summary"""
        
        passed = len([r for r in results if r.get('status') == 'PASS'])
        failed = len([r for r in results if r.get('status') == 'FAIL'])
        errors = len([r for r in results if r.get('status') == 'ERROR'])
        total = len(results)
        
        success_rate = (passed / total * 100) if total > 0 else 0
        
        # Calculate grade
        if success_rate >= 95:
            grade = "A+ (Championship Integration)"
        elif success_rate >= 90:
            grade = "A (Excellent Integration)"
        elif success_rate >= 80:
            grade = "B (Good Integration)"
        elif success_rate >= 70:
            grade = "C (Acceptable Integration)"
        else:
            grade = "F (Integration Issues)"
        
        # App coverage analysis
        app_coverage = {}
        for result in results:
            app = result.get("app_context", "unknown")
            if app not in app_coverage:
                app_coverage[app] = {"total": 0, "passed": 0}
            
            app_coverage[app]["total"] += 1
            if result.get("status") == "PASS":
                app_coverage[app]["passed"] += 1
        
        return {
            "total_tests": total,
            "passed": passed,
            "failed": failed,
            "errors": errors,
            "success_rate": success_rate,
            "grade": grade,
            "app_coverage": app_coverage,
            "integration_ready": success_rate >= 85 and errors == 0
        }


# Pytest integration
@pytest.fixture
async def integration_suite():
    """Pytest fixture for integration test suite"""
    suite = TerraFusionIntegrationTestSuite()
    await suite.setup()
    yield suite
    await suite.teardown()


@pytest.mark.asyncio
async def test_terra_agent_integration(integration_suite):
    """Test TerraAgent integration"""
    test_case = IntegrationTestCase(
        name="terra_agent_basic",
        description="Basic TerraAgent integration",
        app_context="terra_agent",
        workflow_steps=[
            {
                "step": "analysis",
                "query": "Analyze property for development potential",
                "context": {"app": "terra_agent"}
            }
        ],
        expected_outcomes=["analysis"],
        validation_criteria={"provides_analysis": True}
    )
    
    result = await integration_suite.run_integration_test(test_case)
    assert result['status'] in ['PASS', 'FAIL']  # Should complete without error


@pytest.mark.asyncio
async def test_cross_app_workflow(integration_suite):
    """Test cross-application workflow"""
    test_case = IntegrationTestCase(
        name="cross_app_basic",
        description="Basic cross-app workflow",
        app_context="multi_app",
        workflow_steps=[
            {
                "step": "step1",
                "query": "Start property assessment",
                "context": {"app": "terra_agent"}
            },
            {
                "step": "step2",
                "query": "Calculate costs",
                "context": {"app": "costforge_ai"}
            }
        ],
        expected_outcomes=["assessment", "costs"],
        validation_criteria={"completes_workflow": True}
    )
    
    result = await integration_suite.run_integration_test(test_case)
    assert result['status'] in ['PASS', 'FAIL']


# Command line execution
if __name__ == "__main__":
    async def main():
        suite = TerraFusionIntegrationTestSuite()
        await suite.setup()
        
        try:
            results = await suite.run_all_integration_tests()
            
            # Save results
            output_file = Path(__file__).parent / "integration_results.json"
            with open(output_file, 'w') as f:
                json.dump(results, f, indent=2, default=str)
            
            print(f"\n📊 Integration results saved to: {output_file}")
            
        finally:
            await suite.teardown()
    
    asyncio.run(main())
