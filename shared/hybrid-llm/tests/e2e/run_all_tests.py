"""
Master Test Runner for TerraFusion Hybrid LLM End-to-End Testing

Orchestrates comprehensive testing across all test suites and generates
championship-level validation reports for government deployment.
"""

import asyncio
import json
import time
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Any
import argparse
import sys
import os

# Add src to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../../src'))

from test_scenarios import BentonCountyE2ETestSuite
from performance_tests import PerformanceTestSuite
from integration_tests import TerraFusionIntegrationTestSuite


class MasterTestRunner:
    """
    Master test runner for comprehensive TerraFusion Hybrid LLM validation
    
    Coordinates all test suites and generates comprehensive reports
    for government deployment certification.
    """
    
    def __init__(self):
        self.test_results = {}
        self.start_time = None
        self.end_time = None
        
    async def run_comprehensive_test_suite(
        self, 
        include_performance: bool = True,
        include_integration: bool = True,
        include_scenarios: bool = True,
        concurrent_load_users: int = 5,
        save_results: bool = True
    ) -> Dict[str, Any]:
        """
        Run comprehensive test suite covering all aspects of the hybrid LLM system
        
        Args:
            include_performance: Run performance tests
            include_integration: Run integration tests  
            include_scenarios: Run scenario tests
            concurrent_load_users: Number of concurrent users for load testing
            save_results: Save detailed results to files
            
        Returns:
            Comprehensive test results and assessment
        """
        
        print("🏆 TERRAFUSION HYBRID LLM COMPREHENSIVE TEST SUITE")
        print("=" * 80)
        print(f"🗓️  Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        print(f"🎯 Mission: Validate world's first government hybrid LLM system")
        print(f"🏛️  Client: Benton County, Oregon")
        print("=" * 80)
        
        self.start_time = time.time()
        
        # Test Suite 1: Scenario Testing
        if include_scenarios:
            print("\n1️⃣ SCENARIO TESTING SUITE")
            print("-" * 40)
            scenario_suite = BentonCountyE2ETestSuite()
            await scenario_suite.setup()
            
            try:
                self.test_results["scenarios"] = await scenario_suite.run_all_scenarios()
                print(f"✅ Scenario testing complete: {self.test_results['scenarios']['summary']['success_rate']:.1f}% success rate")
            except Exception as e:
                print(f"❌ Scenario testing failed: {str(e)}")
                self.test_results["scenarios"] = {"error": str(e)}
            finally:
                await scenario_suite.teardown()
        
        # Test Suite 2: Performance Testing
        if include_performance:
            print("\n2️⃣ PERFORMANCE TESTING SUITE")
            print("-" * 40)
            performance_suite = PerformanceTestSuite()
            await performance_suite.setup()
            
            try:
                self.test_results["performance"] = await performance_suite.run_full_performance_suite()
                grade = self.test_results["performance"]["overall_assessment"]["grade"]
                print(f"✅ Performance testing complete: Grade {grade}")
            except Exception as e:
                print(f"❌ Performance testing failed: {str(e)}")
                self.test_results["performance"] = {"error": str(e)}
            finally:
                await performance_suite.teardown()
        
        # Test Suite 3: Integration Testing
        if include_integration:
            print("\n3️⃣ INTEGRATION TESTING SUITE")
            print("-" * 40)
            integration_suite = TerraFusionIntegrationTestSuite()
            await integration_suite.setup()
            
            try:
                self.test_results["integration"] = await integration_suite.run_all_integration_tests()
                success_rate = self.test_results["integration"]["summary"]["success_rate"]
                print(f"✅ Integration testing complete: {success_rate:.1f}% success rate")
            except Exception as e:
                print(f"❌ Integration testing failed: {str(e)}")
                self.test_results["integration"] = {"error": str(e)}
            finally:
                await integration_suite.teardown()
        
        self.end_time = time.time()
        
        # Generate comprehensive assessment
        assessment = self._generate_comprehensive_assessment()
        
        # Create final report
        final_report = {
            "test_execution": {
                "start_time": self.start_time,
                "end_time": self.end_time,
                "total_duration": self.end_time - self.start_time,
                "timestamp": datetime.now().isoformat()
            },
            "test_results": self.test_results,
            "comprehensive_assessment": assessment,
            "deployment_recommendation": self._generate_deployment_recommendation(assessment)
        }
        
        # Save results if requested
        if save_results:
            await self._save_test_results(final_report)
        
        # Print final summary
        self._print_final_summary(assessment)
        
        return final_report
    
    def _generate_comprehensive_assessment(self) -> Dict[str, Any]:
        """Generate comprehensive assessment across all test suites"""
        
        assessment = {
            "overall_grade": "Incomplete",
            "championship_ready": False,
            "deployment_ready": False,
            "critical_issues": [],
            "warnings": [],
            "strengths": [],
            "recommendations": []
        }
        
        total_score = 0
        score_components = 0
        
        # Scenario Testing Assessment
        if "scenarios" in self.test_results and "summary" in self.test_results["scenarios"]:
            scenario_results = self.test_results["scenarios"]["summary"]
            scenario_score = scenario_results.get("success_rate", 0)
            
            total_score += scenario_score
            score_components += 1
            
            if scenario_score >= 90:
                assessment["strengths"].append("Excellent scenario test coverage")
            elif scenario_score >= 70:
                assessment["warnings"].append("Some scenario tests need attention")
            else:
                assessment["critical_issues"].append("Multiple scenario test failures")
        
        # Performance Testing Assessment
        if "performance" in self.test_results and "overall_assessment" in self.test_results["performance"]:
            perf_results = self.test_results["performance"]["overall_assessment"]
            perf_score = perf_results.get("success_rate", 0)
            
            total_score += perf_score
            score_components += 1
            
            if perf_results.get("championship_ready", False):
                assessment["strengths"].append("Championship-level performance achieved")
            elif perf_score >= 80:
                assessment["warnings"].append("Performance meets standards with minor issues")
            else:
                assessment["critical_issues"].append("Performance below championship standards")
                
            # Add specific performance issues
            for issue in perf_results.get("issues", []):
                if "response time" in issue.lower() or "error rate" in issue.lower():
                    assessment["critical_issues"].append(f"Performance: {issue}")
                else:
                    assessment["warnings"].append(f"Performance: {issue}")
        
        # Integration Testing Assessment
        if "integration" in self.test_results and "summary" in self.test_results["integration"]:
            integration_results = self.test_results["integration"]["summary"]
            integration_score = integration_results.get("success_rate", 0)
            
            total_score += integration_score
            score_components += 1
            
            if integration_results.get("integration_ready", False):
                assessment["strengths"].append("Excellent integration across all TerraFusion apps")
            elif integration_score >= 80:
                assessment["warnings"].append("Most integrations working with minor issues")
            else:
                assessment["critical_issues"].append("Integration issues across TerraFusion apps")
        
        # Calculate overall grade
        if score_components > 0:
            overall_score = total_score / score_components
            
            if overall_score >= 95:
                assessment["overall_grade"] = "A+ (Championship Excellence)"
                assessment["championship_ready"] = True
                assessment["deployment_ready"] = True
            elif overall_score >= 90:
                assessment["overall_grade"] = "A (Excellent)"
                assessment["deployment_ready"] = len(assessment["critical_issues"]) == 0
            elif overall_score >= 80:
                assessment["overall_grade"] = "B (Good)"
                assessment["deployment_ready"] = len(assessment["critical_issues"]) == 0
            elif overall_score >= 70:
                assessment["overall_grade"] = "C (Acceptable)"
                assessment["deployment_ready"] = False
            else:
                assessment["overall_grade"] = "F (Needs Improvement)"
                assessment["deployment_ready"] = False
            
            assessment["overall_score"] = overall_score
        
        # Generate recommendations
        if assessment["championship_ready"]:
            assessment["recommendations"].append("🏆 System ready for immediate production deployment")
            assessment["recommendations"].append("🚀 Proceed with Benton County rollout")
        elif assessment["deployment_ready"]:
            assessment["recommendations"].append("✅ System ready for staged deployment")
            assessment["recommendations"].append("⚠️  Monitor performance during initial rollout")
        else:
            assessment["recommendations"].append("🔧 Address critical issues before deployment")
            assessment["recommendations"].append("🧪 Rerun tests after fixes")
        
        return assessment
    
    def _generate_deployment_recommendation(self, assessment: Dict[str, Any]) -> Dict[str, Any]:
        """Generate deployment recommendation based on test results"""
        
        if assessment["championship_ready"]:
            return {
                "recommendation": "IMMEDIATE_DEPLOYMENT",
                "confidence": "HIGH",
                "timeline": "Ready for immediate production deployment",
                "next_steps": [
                    "Deploy to production environment",
                    "Begin staff training",
                    "Start monitoring production metrics",
                    "Plan expansion to other counties"
                ]
            }
        elif assessment["deployment_ready"]:
            return {
                "recommendation": "STAGED_DEPLOYMENT", 
                "confidence": "MEDIUM",
                "timeline": "Ready for staged deployment with monitoring",
                "next_steps": [
                    "Deploy to staging environment",
                    "Conduct limited production pilot",
                    "Monitor performance closely",
                    "Address any issues before full rollout"
                ]
            }
        else:
            return {
                "recommendation": "HOLD_DEPLOYMENT",
                "confidence": "LOW",
                "timeline": "Address critical issues before deployment",
                "next_steps": [
                    "Fix critical issues identified in testing",
                    "Rerun comprehensive test suite",
                    "Conduct additional validation",
                    "Re-evaluate deployment readiness"
                ]
            }
    
    async def _save_test_results(self, final_report: Dict[str, Any]):
        """Save comprehensive test results to files"""
        
        # Create results directory
        results_dir = Path(__file__).parent / "comprehensive_results"
        results_dir.mkdir(exist_ok=True)
        
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        
        # Save main report
        main_report_file = results_dir / f"comprehensive_test_report_{timestamp}.json"
        with open(main_report_file, 'w') as f:
            json.dump(final_report, f, indent=2, default=str)
        
        # Save executive summary
        executive_summary = {
            "test_date": datetime.now().isoformat(),
            "overall_grade": final_report["comprehensive_assessment"]["overall_grade"],
            "championship_ready": final_report["comprehensive_assessment"]["championship_ready"],
            "deployment_ready": final_report["comprehensive_assessment"]["deployment_ready"],
            "deployment_recommendation": final_report["deployment_recommendation"],
            "key_metrics": self._extract_key_metrics(final_report),
            "critical_issues": final_report["comprehensive_assessment"]["critical_issues"],
            "strengths": final_report["comprehensive_assessment"]["strengths"]
        }
        
        summary_file = results_dir / f"executive_summary_{timestamp}.json"
        with open(summary_file, 'w') as f:
            json.dump(executive_summary, f, indent=2, default=str)
        
        # Generate markdown report
        markdown_report = self._generate_markdown_report(final_report)
        markdown_file = results_dir / f"test_report_{timestamp}.md"
        with open(markdown_file, 'w') as f:
            f.write(markdown_report)
        
        print(f"\n📊 Test results saved:")
        print(f"   📋 Main Report: {main_report_file}")
        print(f"   📈 Executive Summary: {summary_file}")
        print(f"   📝 Markdown Report: {markdown_file}")
    
    def _extract_key_metrics(self, final_report: Dict[str, Any]) -> Dict[str, Any]:
        """Extract key metrics for executive summary"""
        
        metrics = {}
        
        # Scenario metrics
        if "scenarios" in final_report["test_results"]:
            scenario_summary = final_report["test_results"]["scenarios"].get("summary", {})
            metrics["scenario_success_rate"] = scenario_summary.get("success_rate", 0)
            metrics["total_scenarios"] = scenario_summary.get("total_tests", 0)
        
        # Performance metrics
        if "performance" in final_report["test_results"]:
            perf_data = final_report["test_results"]["performance"]
            if "concurrent_load" in perf_data:
                metrics["avg_response_time"] = perf_data["concurrent_load"].avg_response_time
                metrics["requests_per_second"] = perf_data["concurrent_load"].requests_per_second
                metrics["error_rate"] = perf_data["concurrent_load"].error_rate
        
        # Integration metrics
        if "integration" in final_report["test_results"]:
            integration_summary = final_report["test_results"]["integration"].get("summary", {})
            metrics["integration_success_rate"] = integration_summary.get("success_rate", 0)
            metrics["apps_tested"] = len(integration_summary.get("app_coverage", {}))
        
        return metrics
    
    def _generate_markdown_report(self, final_report: Dict[str, Any]) -> str:
        """Generate markdown test report"""
        
        assessment = final_report["comprehensive_assessment"]
        deployment = final_report["deployment_recommendation"]
        
        report = f"""# TerraFusion Hybrid LLM Comprehensive Test Report

**Test Date**: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}  
**System**: World's First Government Hybrid LLM  
**Client**: Benton County, Oregon  
**Overall Grade**: {assessment['overall_grade']}

---

## 🎯 EXECUTIVE SUMMARY

### Overall Assessment
- **Grade**: {assessment['overall_grade']}
- **Championship Ready**: {'✅ YES' if assessment['championship_ready'] else '❌ NO'}
- **Deployment Ready**: {'✅ YES' if assessment['deployment_ready'] else '❌ NO'}

### Deployment Recommendation
- **Recommendation**: {deployment['recommendation']}
- **Confidence**: {deployment['confidence']}
- **Timeline**: {deployment['timeline']}

---

## 📊 TEST RESULTS SUMMARY

"""
        
        # Add scenario results
        if "scenarios" in final_report["test_results"]:
            scenario_summary = final_report["test_results"]["scenarios"].get("summary", {})
            report += f"""### Scenario Testing
- **Success Rate**: {scenario_summary.get('success_rate', 0):.1f}%
- **Total Tests**: {scenario_summary.get('total_tests', 0)}
- **Passed**: {scenario_summary.get('passed', 0)}
- **Failed**: {scenario_summary.get('failed', 0)}

"""
        
        # Add performance results
        if "performance" in final_report["test_results"]:
            perf_assessment = final_report["test_results"]["performance"].get("overall_assessment", {})
            report += f"""### Performance Testing
- **Grade**: {perf_assessment.get('grade', 'N/A')}
- **Championship Ready**: {'✅ YES' if perf_assessment.get('championship_ready', False) else '❌ NO'}
- **Success Rate**: {perf_assessment.get('success_rate', 0):.1f}%

"""
        
        # Add integration results
        if "integration" in final_report["test_results"]:
            integration_summary = final_report["test_results"]["integration"].get("summary", {})
            report += f"""### Integration Testing
- **Success Rate**: {integration_summary.get('success_rate', 0):.1f}%
- **Grade**: {integration_summary.get('grade', 'N/A')}
- **Apps Tested**: {len(integration_summary.get('app_coverage', {}))}

"""
        
        # Add strengths and issues
        report += f"""---

## 🏆 STRENGTHS
"""
        for strength in assessment.get('strengths', []):
            report += f"- {strength}\n"
        
        if assessment.get('critical_issues'):
            report += f"""
## ⚠️ CRITICAL ISSUES
"""
            for issue in assessment['critical_issues']:
                report += f"- {issue}\n"
        
        if assessment.get('warnings'):
            report += f"""
## 🔶 WARNINGS
"""
            for warning in assessment['warnings']:
                report += f"- {warning}\n"
        
        # Add recommendations
        report += f"""
---

## 🚀 RECOMMENDATIONS

"""
        for rec in assessment.get('recommendations', []):
            report += f"- {rec}\n"
        
        report += f"""
### Next Steps
"""
        for step in deployment.get('next_steps', []):
            report += f"1. {step}\n"
        
        report += f"""
---

*Report generated by TerraFusion Hybrid LLM Test Suite*  
*Benton County Government AI Initiative*
"""
        
        return report
    
    def _print_final_summary(self, assessment: Dict[str, Any]):
        """Print final test summary"""
        
        print("\n" + "=" * 80)
        print("🏆 COMPREHENSIVE TEST SUITE COMPLETE")
        print("=" * 80)
        
        print(f"📊 Overall Grade: {assessment['overall_grade']}")
        print(f"🏆 Championship Ready: {'✅ YES' if assessment['championship_ready'] else '❌ NO'}")
        print(f"🚀 Deployment Ready: {'✅ YES' if assessment['deployment_ready'] else '❌ NO'}")
        
        if assessment['strengths']:
            print(f"\n🏆 STRENGTHS:")
            for strength in assessment['strengths']:
                print(f"   ✅ {strength}")
        
        if assessment['critical_issues']:
            print(f"\n⚠️  CRITICAL ISSUES:")
            for issue in assessment['critical_issues']:
                print(f"   ❌ {issue}")
        
        if assessment['warnings']:
            print(f"\n🔶 WARNINGS:")
            for warning in assessment['warnings']:
                print(f"   ⚠️  {warning}")
        
        print(f"\n🚀 RECOMMENDATIONS:")
        for rec in assessment['recommendations']:
            print(f"   • {rec}")
        
        total_time = self.end_time - self.start_time
        print(f"\n⏱️  Total Test Time: {total_time:.2f} seconds")
        print("=" * 80)


async def main():
    """Main execution function with command line argument support"""
    
    parser = argparse.ArgumentParser(description="TerraFusion Hybrid LLM Comprehensive Test Suite")
    parser.add_argument("--skip-performance", action="store_true", help="Skip performance tests")
    parser.add_argument("--skip-integration", action="store_true", help="Skip integration tests") 
    parser.add_argument("--skip-scenarios", action="store_true", help="Skip scenario tests")
    parser.add_argument("--concurrent-users", type=int, default=5, help="Number of concurrent users for load testing")
    parser.add_argument("--no-save", action="store_true", help="Don't save results to files")
    
    args = parser.parse_args()
    
    runner = MasterTestRunner()
    
    try:
        results = await runner.run_comprehensive_test_suite(
            include_performance=not args.skip_performance,
            include_integration=not args.skip_integration,
            include_scenarios=not args.skip_scenarios,
            concurrent_load_users=args.concurrent_users,
            save_results=not args.no_save
        )
        
        # Exit with appropriate code
        if results["comprehensive_assessment"]["deployment_ready"]:
            sys.exit(0)  # Success
        else:
            sys.exit(1)  # Issues found
            
    except Exception as e:
        print(f"💥 Test suite execution failed: {str(e)}")
        sys.exit(2)  # Execution error


if __name__ == "__main__":
    asyncio.run(main())
