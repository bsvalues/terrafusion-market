# CHAMPIONSHIP LOAD TESTING MAKEFILE
# Brady Standard Excellence - Build and Execute Load Tests

.PHONY: all build test clean championship dev staging prod quick help install deps check format lint docs

# Default target
all: build

# Variables
CARGO := cargo
TARGET_DIR := target
RELEASE_DIR := $(TARGET_DIR)/release
DEBUG_DIR := $(TARGET_DIR)/debug
RESULTS_DIR := ../load-test-results
DOCS_DIR := docs

# Colors for output
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[1;33m
BLUE := \033[0;34m
PURPLE := \033[0;35m
CYAN := \033[0;36m
NC := \033[0m # No Color

# Help target
help: ## Show this help message
	@echo -e "$(PURPLE)🏆 TerraFusion Championship Load Testing Makefile$(NC)"
	@echo -e "$(PURPLE)Brady Standard Excellence$(NC)"
	@echo ""
	@echo "Available targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(CYAN)%-20s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Installation and dependencies
install: ## Install Rust and dependencies
	@echo -e "$(BLUE)🔧 Installing dependencies...$(NC)"
	curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
	rustup update
	rustup component add clippy rustfmt
	@echo -e "$(GREEN)✅ Dependencies installed$(NC)"

deps: ## Check and install cargo dependencies
	@echo -e "$(BLUE)📦 Installing cargo dependencies...$(NC)"
	$(CARGO) fetch
	@echo -e "$(GREEN)✅ Dependencies fetched$(NC)"

# Build targets
build: ## Build load testing framework in release mode
	@echo -e "$(PURPLE)🏆 BUILDING CHAMPIONSHIP LOAD TESTING FRAMEWORK$(NC)"
	$(CARGO) build --release
	@echo -e "$(GREEN)✅ Championship build completed$(NC)"

build-debug: ## Build in debug mode
	@echo -e "$(YELLOW)🔨 Building in debug mode...$(NC)"
	$(CARGO) build
	@echo -e "$(GREEN)✅ Debug build completed$(NC)"

build-all: build build-debug ## Build both release and debug versions

# Testing targets
test: ## Run all tests
	@echo -e "$(BLUE)🧪 Running unit tests...$(NC)"
	$(CARGO) test
	@echo -e "$(GREEN)✅ All tests passed$(NC)"

test-verbose: ## Run tests with verbose output
	@echo -e "$(BLUE)🧪 Running tests (verbose)...$(NC)"
	$(CARGO) test -- --nocapture

# Championship load testing
championship: build ## Execute championship load test (1000x multiplier)
	@echo -e "$(PURPLE)🏆 EXECUTING CHAMPIONSHIP LOAD TEST$(NC)"
	@echo -e "$(PURPLE)Brady Standard Excellence - 1000x Load$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type full \
		--duration 300 \
		--users 1000 \
		--multiplier 1000 \
		--memory 8192 \
		--db-connections 1000 \
		--output $(RESULTS_DIR)
	@echo -e "$(GREEN)✅ Championship test completed$(NC)"

# Environment-specific tests
dev: build-debug ## Execute development load test
	@echo -e "$(CYAN)🔧 DEVELOPMENT LOAD TEST$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/debug/championship_load_test \
		--test-type full \
		--duration 60 \
		--users 10 \
		--multiplier 1 \
		--memory 1024 \
		--db-connections 10 \
		--output $(RESULTS_DIR)

staging: build ## Execute staging load test
	@echo -e "$(YELLOW)🎭 STAGING LOAD TEST$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type full \
		--duration 180 \
		--users 100 \
		--multiplier 10 \
		--memory 4096 \
		--db-connections 100 \
		--output $(RESULTS_DIR)

prod: build ## Execute production load test
	@echo -e "$(RED)🏭 PRODUCTION LOAD TEST$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type full \
		--duration 600 \
		--users 500 \
		--multiplier 100 \
		--memory 8192 \
		--db-connections 500 \
		--output $(RESULTS_DIR)

# Quick tests for specific components
quick-db: build ## Quick database load test
	@echo -e "$(CYAN)🗄️ Quick Database Test$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type database \
		--duration 120 \
		--users 100 \
		--multiplier 10 \
		--db-connections 200 \
		--output $(RESULTS_DIR)

quick-ipc: build ## Quick IPC load test
	@echo -e "$(CYAN)📡 Quick IPC Test$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type ipc \
		--duration 120 \
		--users 100 \
		--multiplier 10 \
		--output $(RESULTS_DIR)

quick-memory: build ## Quick memory stress test
	@echo -e "$(CYAN)🧠 Quick Memory Test$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type memory \
		--duration 120 \
		--users 50 \
		--multiplier 5 \
		--memory 4096 \
		--output $(RESULTS_DIR)

quick-stress: build ## Quick backend stress test
	@echo -e "$(CYAN)🔥 Quick Stress Test$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type stress \
		--duration 120 \
		--users 200 \
		--multiplier 10 \
		--output $(RESULTS_DIR)

quick-users: build ## Quick virtual users test
	@echo -e "$(CYAN)👥 Quick Virtual Users Test$(NC)"
	mkdir -p $(RESULTS_DIR)
	./target/release/championship_load_test \
		--test-type users \
		--duration 120 \
		--users 50 \
		--multiplier 5 \
		--output $(RESULTS_DIR)

# Code quality
check: ## Run cargo check
	@echo -e "$(BLUE)🔍 Running cargo check...$(NC)"
	$(CARGO) check
	@echo -e "$(GREEN)✅ Check completed$(NC)"

format: ## Format code with rustfmt
	@echo -e "$(BLUE)🎨 Formatting code...$(NC)"
	$(CARGO) fmt
	@echo -e "$(GREEN)✅ Code formatted$(NC)"

format-check: ## Check if code is formatted
	@echo -e "$(BLUE)🔍 Checking code format...$(NC)"
	$(CARGO) fmt -- --check

lint: ## Run clippy linter
	@echo -e "$(BLUE)🧹 Running clippy...$(NC)"
	$(CARGO) clippy -- -D warnings
	@echo -e "$(GREEN)✅ Linting completed$(NC)"

# Performance and optimization
benchmark: build ## Run benchmarks
	@echo -e "$(PURPLE)🏃 Running benchmarks...$(NC)"
	$(CARGO) bench
	@echo -e "$(GREEN)✅ Benchmarks completed$(NC)"

profile: build ## Build with profiling enabled
	@echo -e "$(YELLOW)📊 Building with profiling...$(NC)"
	$(CARGO) build --release --features profiling

# Documentation
docs: ## Generate documentation
	@echo -e "$(BLUE)📚 Generating documentation...$(NC)"
	$(CARGO) doc --no-deps --open
	@echo -e "$(GREEN)✅ Documentation generated$(NC)"

docs-private: ## Generate documentation including private items
	@echo -e "$(BLUE)📚 Generating full documentation...$(NC)"
	$(CARGO) doc --no-deps --document-private-items --open

# Automation and CI/CD
ci: check test lint format-check ## Run CI pipeline
	@echo -e "$(GREEN)✅ CI pipeline completed$(NC)"

pre-commit: format lint test ## Pre-commit checks
	@echo -e "$(GREEN)✅ Pre-commit checks passed$(NC)"

# Monitoring and analysis
monitor: ## Start system monitoring dashboard
	@echo -e "$(CYAN)📊 Starting monitoring dashboard...$(NC)"
	@if command -v htop > /dev/null 2>&1; then \
		htop; \
	else \
		top; \
	fi

analyze-results: ## Analyze latest test results
	@echo -e "$(BLUE)📊 Analyzing latest results...$(NC)"
	@if [ -f "$(RESULTS_DIR)/championship_load_test_report.json" ]; then \
		echo "Latest test results:"; \
		jq -r '.test_summary' $(RESULTS_DIR)/championship_load_test_report.json 2>/dev/null || echo "JSON parsing failed"; \
	else \
		echo "No results file found at $(RESULTS_DIR)/championship_load_test_report.json"; \
	fi

view-report: ## Open latest HTML report
	@echo -e "$(CYAN)🌐 Opening latest report...$(NC)"
	@if [ -f "$(RESULTS_DIR)/championship_load_test_report.html" ]; then \
		if command -v xdg-open > /dev/null 2>&1; then \
			xdg-open $(RESULTS_DIR)/championship_load_test_report.html; \
		else \
			echo "Report available at: $(RESULTS_DIR)/championship_load_test_report.html"; \
		fi \
	else \
		echo "No HTML report found. Run a test first."; \
	fi

# Database management
db-setup: ## Setup test databases
	@echo -e "$(BLUE)🗄️ Setting up test databases...$(NC)"
	mkdir -p databases
	@echo -e "$(GREEN)✅ Database directories created$(NC)"

db-clean: ## Clean test databases
	@echo -e "$(YELLOW)🧹 Cleaning test databases...$(NC)"
	rm -rf databases/*.db
	@echo -e "$(GREEN)✅ Test databases cleaned$(NC)"

# Maintenance
clean: ## Clean build artifacts
	@echo -e "$(YELLOW)🧹 Cleaning build artifacts...$(NC)"
	$(CARGO) clean
	rm -rf $(RESULTS_DIR)
	@echo -e "$(GREEN)✅ Clean completed$(NC)"

clean-all: clean db-clean ## Clean everything including databases

reset: clean-all deps build ## Reset and rebuild everything
	@echo -e "$(GREEN)✅ Full reset completed$(NC)"

# Advanced targets
stress-all: ## Run all stress tests sequentially
	@echo -e "$(PURPLE)🔥 RUNNING ALL STRESS TESTS$(NC)"
	$(MAKE) quick-db
	$(MAKE) quick-ipc
	$(MAKE) quick-memory
	$(MAKE) quick-stress
	$(MAKE) quick-users
	@echo -e "$(GREEN)✅ All stress tests completed$(NC)"

championship-suite: ## Run complete championship test suite
	@echo -e "$(PURPLE)🏆 CHAMPIONSHIP TEST SUITE$(NC)"
	@echo -e "$(PURPLE)Phase 1: Component Tests$(NC)"
	$(MAKE) stress-all
	@echo -e "$(PURPLE)Phase 2: Championship Load Test$(NC)"
	$(MAKE) championship
	@echo -e "$(PURPLE)Phase 3: Analysis$(NC)"
	$(MAKE) analyze-results
	@echo -e "$(GREEN)🏆 CHAMPIONSHIP SUITE COMPLETED$(NC)"

# Release management
release: ## Prepare release build
	@echo -e "$(PURPLE)🚀 Preparing release build...$(NC)"
	$(CARGO) build --release --locked
	$(CARGO) test --release
	@echo -e "$(GREEN)✅ Release build ready$(NC)"

package: release ## Package for distribution
	@echo -e "$(BLUE)📦 Packaging for distribution...$(NC)"
	mkdir -p dist
	cp target/release/championship_load_test dist/
	cp -r ../scripts dist/
	tar -czf dist/terrafusion-load-testing.tar.gz -C dist .
	@echo -e "$(GREEN)✅ Package created: dist/terrafusion-load-testing.tar.gz$(NC)"

# Development workflow
dev-loop: ## Development loop: format, check, test
	@echo -e "$(CYAN)🔄 Development loop...$(NC)"
	$(MAKE) format
	$(MAKE) check
	$(MAKE) test
	@echo -e "$(GREEN)✅ Development loop completed$(NC)"

watch: ## Watch for changes and run tests
	@echo -e "$(CYAN)👀 Watching for changes...$(NC)"
	$(CARGO) watch -x test

# Debugging
debug-build: build-debug ## Build and run with debugging
	@echo -e "$(YELLOW)🐛 Debug build ready$(NC)"
	@echo "Run with: RUST_LOG=debug ./target/debug/championship_load_test"

# System information
info: ## Display system information
	@echo -e "$(BLUE)ℹ️ System Information:$(NC)"
	@echo "Rust version: $$(rustc --version)"
	@echo "Cargo version: $$(cargo --version)"
	@echo "System: $$(uname -a)"
	@echo "Available memory: $$(free -h | grep '^Mem:' | awk '{print $$2}')"
	@echo "CPU cores: $$(nproc)"
	@echo "Load average: $$(uptime | awk -F'load average:' '{print $$2}')"

# Performance tuning
tune: ## Apply performance tunings
	@echo -e "$(PURPLE)⚡ Applying performance tunings...$(NC)"
	@echo "Setting environment variables for maximum performance:"
	@echo "export RUSTFLAGS='-C target-cpu=native'"
	@echo "export CARGO_PROFILE_RELEASE_LTO=true"
	@echo "export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1"
	@echo "To apply: source <(make tune)"
	@echo -e "$(GREEN)✅ Performance tuning ready$(NC)"