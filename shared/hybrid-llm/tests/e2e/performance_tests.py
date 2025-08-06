"""
Performance End-to-End Tests for TerraFusion Hybrid LLM System

Validates system performance under various load conditions and
ensures championship-level response times and throughput.
"""

import asyncio
import pytest
import time
import statistics
import psutil
import json
from typing import Dict, List, Any, Optional
from dataclasses import dataclass
from pathlib import Path
import sys
import os
import concurrent.futures
import threading

# Add src to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../../src'))

from hybrid_service import HybridLLMService, QueryRequest


@dataclass
class PerformanceMetrics:
    """Performance metrics for a test run"""
    total_requests: int
    successful_requests: int
    failed_requests: int
    total_time: float
    avg_response_time: float
    min_response_time: float
    max_response_time: float
    p95_response_time: float
    p99_response_time: float
    requests_per_second: float
    peak_memory_mb: float
    peak_cpu_percent: float
    model_distribution: Dict[str, int]
    error_rate: float


class PerformanceTestSuite:
    """
    Performance testing suite for TerraFusion Hybrid LLM
    
    Tests system performance under various load conditions to ensure
    championship-level performance standards are met.
    """
    
    def __init__(self):
        self.service = None
        self.system_monitor = SystemMonitor()
        
    async def setup(self):
        """Setup performance test environment"""
        print("🚀 Setting up Performance Test Suite...")
        self.service = HybridLLMService()
        
        # Warm up the system
        await self._warmup_system()
        print("✅ Performance test environment ready")
    
    async def teardown(self):
        """Cleanup test environment"""
        if self.service:
            await self.service.shutdown()
        print("🧹 Performance test environment cleaned up")
    
    async def _warmup_system(self):
        """Warm up the system with a few test queries"""
        warmup_queries = [
            "What is Benton County?",
            "Calculate average property value",
            "Analyze property trends"
        ]
        
        for query in warmup_queries:
            try:
                await self.service.query(QueryRequest(query=query))
            except Exception:
                pass  # Ignore warmup errors
    
    async def test_response_time_targets(self) -> Dict[str, Any]:
        """Test response time targets for different query types"""
        
        test_cases = [
            {
                "name": "simple_queries",
                "queries": [
                    "What is Benton County?",
                    "How much does a house cost?",
                    "What is property tax?",
                    "Where is Corvallis?",
                    "What is zoning?"
                ],
                "target_time": 2.0,  # Championship target: <2s for simple queries
                "expected_model": "local"
            },
            {
                "name": "medium_complexity",
                "queries": [
                    "Calculate average property value in Corvallis",
                    "Estimate building costs for 2000 sq ft home",
                    "Compare property values between Albany and Philomath",
                    "Research current building permit requirements",
                    "Analyze property tax rates across the county"
                ],
                "target_time": 5.0,  # Championship target: <5s for medium queries
                "expected_model": "gpt_oss_20b"
            },
            {
                "name": "complex_analysis",
                "queries": [
                    "Analyze the complex relationship between property values, demographics, and economic factors in Benton County",
                    "Evaluate the impact of Oregon State University on local real estate markets with multi-factor analysis",
                    "Comprehensive assessment of development potential considering zoning, infrastructure, and market conditions"
                ],
                "target_time": 15.0,  # Championship target: <15s for complex queries
                "expected_model": "gpt_oss_120b"
            }
        ]
        
        results = {}
        
        for test_case in test_cases:
            print(f"🧪 Testing {test_case['name']} response times...")
            
            response_times = []
            models_used = []
            
            for query in test_case['queries']:
                start_time = time.time()
                
                try:
                    response = await self.service.query(QueryRequest(query=query))
                    response_time = time.time() - start_time
                    
                    response_times.append(response_time)
                    models_used.append(response.model_used.value if response.model_used else "unknown")
                    
                except Exception as e:
                    print(f"❌ Query failed: {query} - {str(e)}")
            
            # Calculate metrics
            if response_times:
                avg_time = statistics.mean(response_times)
                max_time = max(response_times)
                p95_time = statistics.quantiles(response_times, n=20)[18] if len(response_times) > 1 else avg_time
                
                target_met = max_time <= test_case['target_time']
                
                results[test_case['name']] = {
                    "avg_response_time": avg_time,
                    "max_response_time": max_time,
                    "p95_response_time": p95_time,
                    "target_time": test_case['target_time'],
                    "target_met": target_met,
                    "models_used": models_used,
                    "query_count": len(response_times)
                }
                
                status = "✅ PASS" if target_met else "❌ FAIL"
                print(f"{status} {test_case['name']}: {avg_time:.2f}s avg, {max_time:.2f}s max (target: {test_case['target_time']}s)")
            else:
                results[test_case['name']] = {"error": "No successful queries"}
        
        return results
    
    async def test_concurrent_load(self, concurrent_users: int = 10, queries_per_user: int = 5) -> PerformanceMetrics:
        """Test system under concurrent load"""
        
        print(f"🚀 Testing concurrent load: {concurrent_users} users, {queries_per_user} queries each")
        
        # Test queries representing typical government workload
        test_queries = [
            "What is the average property value in Benton County?",
            "Calculate building costs for residential property",
            "Research property tax rates in Corvallis",
            "Analyze zoning requirements for commercial development",
            "Estimate permit processing time for new construction",
            "Compare property values across county subregions",
            "Evaluate building code compliance requirements",
            "Research market trends for agricultural properties"
        ]
        
        # Start system monitoring
        self.system_monitor.start_monitoring()
        
        start_time = time.time()
        
        # Create concurrent tasks
        tasks = []
        for user_id in range(concurrent_users):
            for query_id in range(queries_per_user):
                query = test_queries[query_id % len(test_queries)]
                task = self._execute_query_with_metrics(
                    query=f"{query} (user {user_id}, query {query_id})",
                    user_id=f"user_{user_id}",
                    query_id=f"query_{query_id}"
                )
                tasks.append(task)
        
        # Execute all queries concurrently
        results = await asyncio.gather(*tasks, return_exceptions=True)
        
        total_time = time.time() - start_time
        
        # Stop monitoring and get peak metrics
        peak_memory, peak_cpu = self.system_monitor.stop_monitoring()
        
        # Analyze results
        successful_results = [r for r in results if isinstance(r, dict) and 'response_time' in r]
        failed_results = [r for r in results if isinstance(r, Exception) or (isinstance(r, dict) and 'error' in r)]
        
        if successful_results:
            response_times = [r['response_time'] for r in successful_results]
            models_used = [r['model_used'] for r in successful_results]
            
            # Calculate model distribution
            model_distribution = {}
            for model in models_used:
                model_distribution[model] = model_distribution.get(model, 0) + 1
            
            metrics = PerformanceMetrics(
                total_requests=len(results),
                successful_requests=len(successful_results),
                failed_requests=len(failed_results),
                total_time=total_time,
                avg_response_time=statistics.mean(response_times),
                min_response_time=min(response_times),
                max_response_time=max(response_times),
                p95_response_time=statistics.quantiles(response_times, n=20)[18] if len(response_times) > 1 else statistics.mean(response_times),
                p99_response_time=statistics.quantiles(response_times, n=100)[98] if len(response_times) > 1 else statistics.mean(response_times),
                requests_per_second=len(successful_results) / total_time if total_time > 0 else 0,
                peak_memory_mb=peak_memory,
                peak_cpu_percent=peak_cpu,
                model_distribution=model_distribution,
                error_rate=(len(failed_results) / len(results)) * 100 if results else 0
            )
        else:
            # All requests failed
            metrics = PerformanceMetrics(
                total_requests=len(results),
                successful_requests=0,
                failed_requests=len(failed_results),
                total_time=total_time,
                avg_response_time=0,
                min_response_time=0,
                max_response_time=0,
                p95_response_time=0,
                p99_response_time=0,
                requests_per_second=0,
                peak_memory_mb=peak_memory,
                peak_cpu_percent=peak_cpu,
                model_distribution={},
                error_rate=100.0
            )
        
        # Print results
        print(f"📊 Concurrent Load Test Results:")
        print(f"   Total Requests: {metrics.total_requests}")
        print(f"   Successful: {metrics.successful_requests}")
        print(f"   Failed: {metrics.failed_requests}")
        print(f"   Error Rate: {metrics.error_rate:.1f}%")
        print(f"   Avg Response Time: {metrics.avg_response_time:.2f}s")
        print(f"   P95 Response Time: {metrics.p95_response_time:.2f}s")
        print(f"   Requests/Second: {metrics.requests_per_second:.2f}")
        print(f"   Peak Memory: {metrics.peak_memory_mb:.1f}MB")
        print(f"   Peak CPU: {metrics.peak_cpu_percent:.1f}%")
        
        return metrics
    
    async def _execute_query_with_metrics(self, query: str, user_id: str, query_id: str) -> Dict[str, Any]:
        """Execute a single query and return metrics"""
        
        start_time = time.time()
        
        try:
            request = QueryRequest(
                query=query,
                user_id=user_id,
                session_id=f"{user_id}_{query_id}"
            )
            
            response = await self.service.query(request)
            response_time = time.time() - start_time
            
            return {
                "user_id": user_id,
                "query_id": query_id,
                "response_time": response_time,
                "model_used": response.model_used.value if response.model_used else "unknown",
                "tools_used": response.tools_used or [],
                "response_length": len(response.content),
                "success": True
            }
            
        except Exception as e:
            return {
                "user_id": user_id,
                "query_id": query_id,
                "response_time": time.time() - start_time,
                "error": str(e),
                "success": False
            }
    
    async def test_memory_usage_under_load(self) -> Dict[str, Any]:
        """Test memory usage patterns under sustained load"""
        
        print("🧠 Testing memory usage under sustained load...")
        
        # Monitor memory usage during sustained queries
        memory_samples = []
        query_count = 50  # Sustained load test
        
        test_queries = [
            "Simple query: What is Benton County?",
            "Medium query: Calculate average property values in Corvallis with regional factors",
            "Complex query: Analyze comprehensive relationship between property values, demographics, economic factors, and zoning regulations across Benton County"
        ]
        
        for i in range(query_count):
            # Sample memory before query
            memory_before = psutil.Process().memory_info().rss / 1024 / 1024  # MB
            
            # Execute query
            query = test_queries[i % len(test_queries)]
            try:
                await self.service.query(QueryRequest(query=f"{query} (iteration {i})"))
            except Exception:
                pass  # Continue testing even if individual queries fail
            
            # Sample memory after query
            memory_after = psutil.Process().memory_info().rss / 1024 / 1024  # MB
            
            memory_samples.append({
                "iteration": i,
                "memory_before_mb": memory_before,
                "memory_after_mb": memory_after,
                "memory_delta_mb": memory_after - memory_before
            })
            
            # Brief pause between queries
            await asyncio.sleep(0.1)
        
        # Analyze memory usage patterns
        memory_deltas = [s["memory_delta_mb"] for s in memory_samples]
        final_memory = memory_samples[-1]["memory_after_mb"]
        initial_memory = memory_samples[0]["memory_before_mb"]
        total_memory_growth = final_memory - initial_memory
        
        # Check for memory leaks (consistent growth)
        avg_growth_per_query = total_memory_growth / query_count
        
        results = {
            "total_queries": query_count,
            "initial_memory_mb": initial_memory,
            "final_memory_mb": final_memory,
            "total_memory_growth_mb": total_memory_growth,
            "avg_growth_per_query_mb": avg_growth_per_query,
            "max_memory_delta_mb": max(memory_deltas),
            "min_memory_delta_mb": min(memory_deltas),
            "memory_leak_detected": avg_growth_per_query > 1.0,  # >1MB per query suggests leak
            "peak_memory_usage_mb": max(s["memory_after_mb"] for s in memory_samples)
        }
        
        print(f"📊 Memory Usage Test Results:")
        print(f"   Initial Memory: {initial_memory:.1f}MB")
        print(f"   Final Memory: {final_memory:.1f}MB")
        print(f"   Total Growth: {total_memory_growth:.1f}MB")
        print(f"   Avg Growth/Query: {avg_growth_per_query:.2f}MB")
        print(f"   Memory Leak: {'⚠️  DETECTED' if results['memory_leak_detected'] else '✅ None detected'}")
        
        return results
    
    async def test_model_switching_performance(self) -> Dict[str, Any]:
        """Test performance of model switching"""
        
        print("🔄 Testing model switching performance...")
        
        # Queries designed to trigger different models
        model_switch_queries = [
            ("Simple local query", "What is Benton County?", "local"),
            ("Complex analysis", "Analyze comprehensive property market trends with multi-factor considerations", "gpt_oss_120b"),
            ("Medium complexity", "Calculate property values with regional factors", "gpt_oss_20b"),
            ("Back to simple", "What is property tax?", "local"),
            ("Tool usage", "Research current property listings and calculate averages", "gpt_oss_20b"),
            ("Privacy sensitive", "Confidential assessment data analysis", "local"),
        ]
        
        switch_times = []
        model_sequence = []
        
        previous_model = None
        
        for query_name, query, expected_model_type in model_switch_queries:
            start_time = time.time()
            
            try:
                response = await self.service.query(QueryRequest(
                    query=query,
                    privacy_level="confidential" if "sensitive" in query_name else "public"
                ))
                
                response_time = time.time() - start_time
                actual_model = response.model_used.value if response.model_used else "unknown"
                
                # Check if model switched
                model_switched = previous_model is not None and previous_model != actual_model
                
                switch_times.append({
                    "query_name": query_name,
                    "expected_model": expected_model_type,
                    "actual_model": actual_model,
                    "response_time": response_time,
                    "model_switched": model_switched,
                    "previous_model": previous_model
                })
                
                model_sequence.append(actual_model)
                previous_model = actual_model
                
                print(f"   {query_name}: {actual_model} ({response_time:.2f}s)")
                
            except Exception as e:
                print(f"❌ {query_name}: Error - {str(e)}")
        
        # Analyze switching performance
        switch_events = [s for s in switch_times if s["model_switched"]]
        non_switch_events = [s for s in switch_times if not s["model_switched"]]
        
        results = {
            "total_queries": len(switch_times),
            "model_switches": len(switch_events),
            "model_sequence": model_sequence,
            "avg_switch_time": statistics.mean([s["response_time"] for s in switch_events]) if switch_events else 0,
            "avg_no_switch_time": statistics.mean([s["response_time"] for s in non_switch_events]) if non_switch_events else 0,
            "switching_overhead": 0,
            "detailed_results": switch_times
        }
        
        if switch_events and non_switch_events:
            results["switching_overhead"] = results["avg_switch_time"] - results["avg_no_switch_time"]
        
        print(f"📊 Model Switching Results:")
        print(f"   Total Queries: {results['total_queries']}")
        print(f"   Model Switches: {results['model_switches']}")
        print(f"   Avg Switch Time: {results['avg_switch_time']:.2f}s")
        print(f"   Switching Overhead: {results['switching_overhead']:.2f}s")
        
        return results
    
    async def run_full_performance_suite(self) -> Dict[str, Any]:
        """Run complete performance test suite"""
        
        print("🏆 Starting TerraFusion Hybrid LLM Performance Test Suite")
        print("=" * 70)
        
        results = {}
        
        # Test 1: Response time targets
        print("\n1️⃣ Testing Response Time Targets...")
        results["response_time_targets"] = await self.test_response_time_targets()
        
        # Test 2: Concurrent load
        print("\n2️⃣ Testing Concurrent Load...")
        results["concurrent_load"] = await self.test_concurrent_load(concurrent_users=5, queries_per_user=3)
        
        # Test 3: Memory usage
        print("\n3️⃣ Testing Memory Usage...")
        results["memory_usage"] = await self.test_memory_usage_under_load()
        
        # Test 4: Model switching
        print("\n4️⃣ Testing Model Switching...")
        results["model_switching"] = await self.test_model_switching_performance()
        
        # Generate overall assessment
        results["overall_assessment"] = self._generate_performance_assessment(results)
        
        print("\n" + "=" * 70)
        print("🏆 PERFORMANCE TEST SUITE COMPLETE")
        print(f"Overall Grade: {results['overall_assessment']['grade']}")
        print(f"Championship Standards: {results['overall_assessment']['championship_ready']}")
        
        return results
    
    def _generate_performance_assessment(self, results: Dict[str, Any]) -> Dict[str, Any]:
        """Generate overall performance assessment"""
        
        # Championship standards
        standards = {
            "simple_query_max": 2.0,    # <2s for simple queries
            "medium_query_max": 5.0,    # <5s for medium queries
            "complex_query_max": 15.0,  # <15s for complex queries
            "max_error_rate": 5.0,      # <5% error rate
            "min_throughput": 2.0,      # >2 requests/second
            "max_memory_growth": 50.0   # <50MB memory growth per 50 queries
        }
        
        passed_checks = 0
        total_checks = 0
        issues = []
        
        # Check response time targets
        if "response_time_targets" in results:
            for test_name, test_result in results["response_time_targets"].items():
                total_checks += 1
                if test_result.get("target_met", False):
                    passed_checks += 1
                else:
                    issues.append(f"Response time target not met for {test_name}")
        
        # Check concurrent load performance
        if "concurrent_load" in results:
            concurrent_metrics = results["concurrent_load"]
            
            total_checks += 1
            if concurrent_metrics.error_rate <= standards["max_error_rate"]:
                passed_checks += 1
            else:
                issues.append(f"Error rate too high: {concurrent_metrics.error_rate}%")
            
            total_checks += 1
            if concurrent_metrics.requests_per_second >= standards["min_throughput"]:
                passed_checks += 1
            else:
                issues.append(f"Throughput too low: {concurrent_metrics.requests_per_second} req/s")
        
        # Check memory usage
        if "memory_usage" in results:
            memory_results = results["memory_usage"]
            
            total_checks += 1
            if not memory_results.get("memory_leak_detected", True):
                passed_checks += 1
            else:
                issues.append("Memory leak detected")
            
            total_checks += 1
            if memory_results.get("total_memory_growth_mb", 100) <= standards["max_memory_growth"]:
                passed_checks += 1
            else:
                issues.append(f"Excessive memory growth: {memory_results['total_memory_growth_mb']}MB")
        
        # Calculate grade
        if total_checks > 0:
            success_rate = (passed_checks / total_checks) * 100
            
            if success_rate >= 95:
                grade = "A+ (Championship)"
            elif success_rate >= 90:
                grade = "A (Excellent)"
            elif success_rate >= 80:
                grade = "B (Good)"
            elif success_rate >= 70:
                grade = "C (Acceptable)"
            else:
                grade = "F (Needs Improvement)"
        else:
            grade = "Incomplete"
            success_rate = 0
        
        return {
            "grade": grade,
            "success_rate": success_rate,
            "passed_checks": passed_checks,
            "total_checks": total_checks,
            "championship_ready": success_rate >= 90 and len(issues) == 0,
            "issues": issues,
            "recommendations": self._generate_recommendations(issues)
        }
    
    def _generate_recommendations(self, issues: List[str]) -> List[str]:
        """Generate performance improvement recommendations"""
        
        recommendations = []
        
        for issue in issues:
            if "response time" in issue.lower():
                recommendations.append("Consider model optimization or hardware upgrades")
            elif "error rate" in issue.lower():
                recommendations.append("Investigate error causes and improve error handling")
            elif "throughput" in issue.lower():
                recommendations.append("Scale horizontally or optimize concurrent processing")
            elif "memory leak" in issue.lower():
                recommendations.append("Review memory management and garbage collection")
            elif "memory growth" in issue.lower():
                recommendations.append("Optimize caching strategies and memory usage")
        
        if not recommendations:
            recommendations.append("Performance meets championship standards - no improvements needed!")
        
        return recommendations


class SystemMonitor:
    """System resource monitoring during performance tests"""
    
    def __init__(self):
        self.monitoring = False
        self.memory_samples = []
        self.cpu_samples = []
        self.monitor_thread = None
    
    def start_monitoring(self):
        """Start system monitoring"""
        self.monitoring = True
        self.memory_samples = []
        self.cpu_samples = []
        
        self.monitor_thread = threading.Thread(target=self._monitor_loop)
        self.monitor_thread.start()
    
    def stop_monitoring(self) -> tuple:
        """Stop monitoring and return peak values"""
        self.monitoring = False
        
        if self.monitor_thread:
            self.monitor_thread.join(timeout=5)
        
        peak_memory = max(self.memory_samples) if self.memory_samples else 0
        peak_cpu = max(self.cpu_samples) if self.cpu_samples else 0
        
        return peak_memory, peak_cpu
    
    def _monitor_loop(self):
        """Monitoring loop running in separate thread"""
        process = psutil.Process()
        
        while self.monitoring:
            try:
                # Sample memory (MB)
                memory_mb = process.memory_info().rss / 1024 / 1024
                self.memory_samples.append(memory_mb)
                
                # Sample CPU (%)
                cpu_percent = process.cpu_percent()
                self.cpu_samples.append(cpu_percent)
                
                time.sleep(0.1)  # Sample every 100ms
                
            except Exception:
                break  # Exit on any error


# Pytest integration
@pytest.fixture
async def performance_suite():
    """Pytest fixture for performance test suite"""
    suite = PerformanceTestSuite()
    await suite.setup()
    yield suite
    await suite.teardown()


@pytest.mark.asyncio
async def test_response_time_championship_standards(performance_suite):
    """Test that response times meet championship standards"""
    results = await performance_suite.test_response_time_targets()
    
    # All test categories should meet their targets
    for test_name, result in results.items():
        assert result.get("target_met", False), f"{test_name} did not meet response time target"


@pytest.mark.asyncio
async def test_concurrent_load_handling(performance_suite):
    """Test system can handle concurrent load"""
    metrics = await performance_suite.test_concurrent_load(concurrent_users=3, queries_per_user=2)
    
    # Error rate should be low
    assert metrics.error_rate <= 10.0, f"Error rate too high: {metrics.error_rate}%"
    
    # Should achieve reasonable throughput
    assert metrics.requests_per_second >= 1.0, f"Throughput too low: {metrics.requests_per_second}"


@pytest.mark.asyncio
async def test_memory_stability(performance_suite):
    """Test memory usage is stable under load"""
    results = await performance_suite.test_memory_usage_under_load()
    
    # Should not detect memory leaks
    assert not results["memory_leak_detected"], "Memory leak detected"
    
    # Memory growth should be reasonable
    assert results["total_memory_growth_mb"] <= 100, f"Excessive memory growth: {results['total_memory_growth_mb']}MB"


# Command line execution
if __name__ == "__main__":
    async def main():
        suite = PerformanceTestSuite()
        await suite.setup()
        
        try:
            results = await suite.run_full_performance_suite()
            
            # Save results
            output_file = Path(__file__).parent / "performance_results.json"
            with open(output_file, 'w') as f:
                json.dump(results, f, indent=2, default=str)
            
            print(f"\n📊 Performance results saved to: {output_file}")
            
        finally:
            await suite.teardown()
    
    asyncio.run(main())
