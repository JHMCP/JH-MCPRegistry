#!/bin/bash

# MCP Registry Endpoint Testing Script
# Tests all required endpoints and validates CORS headers

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="mcp-registry"
SERVICE_NAME="mcp-registry"
INGRESS_NAME="mcp-registry-ingress"

# Get the registry URL
echo -e "${YELLOW}Determining registry URL...${NC}"

# Try to get from ingress first
INGRESS_HOST=$(kubectl get ingress $INGRESS_NAME -n $NAMESPACE -o jsonpath='{.spec.rules[0].host}' 2>/dev/null || echo "")

if [ -n "$INGRESS_HOST" ]; then
    REGISTRY_URL="https://$INGRESS_HOST"
    echo -e "${GREEN}Found ingress host: $INGRESS_HOST${NC}"
else
    # Fallback to port-forward
    echo -e "${YELLOW}Ingress not found, using port-forward...${NC}"
    REGISTRY_URL="http://localhost:8080"
    
    # Check if port-forward is already running
    if ! lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo -e "${YELLOW}Starting port-forward...${NC}"
        kubectl port-forward service/$SERVICE_NAME 8080:80 -n $NAMESPACE &
        PORT_FORWARD_PID=$!
        sleep 3
        echo -e "${GREEN}Port-forward started (PID: $PORT_FORWARD_PID)${NC}"
        echo -e "${YELLOW}Remember to kill the port-forward process when done: kill $PORT_FORWARD_PID${NC}"
    fi
fi

echo -e "\n${YELLOW}Testing MCP Registry endpoints at: $REGISTRY_URL${NC}\n"

# Test function
test_endpoint() {
    local method=$1
    local endpoint=$2
    local description=$3
    local expected_status=${4:-200}
    
    echo -e "${YELLOW}Testing: $description${NC}"
    echo -e "  ${YELLOW}Endpoint: $method $endpoint${NC}"
    
    if [ "$method" = "OPTIONS" ]; then
        response=$(curl -s -w "\n%{http_code}" -X OPTIONS \
            -H "Origin: https://github.com" \
            -H "Access-Control-Request-Method: GET" \
            "$REGISTRY_URL$endpoint" 2>&1)
    else
        response=$(curl -s -w "\n%{http_code}" "$REGISTRY_URL$endpoint" 2>&1)
    fi
    
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | sed '$d')
    
    if [ "$http_code" = "$expected_status" ]; then
        echo -e "  ${GREEN}✓ Status: $http_code (Expected: $expected_status)${NC}"
    else
        echo -e "  ${RED}✗ Status: $http_code (Expected: $expected_status)${NC}"
        return 1
    fi
    
    # Check CORS headers for GET requests
    if [ "$method" = "GET" ] || [ "$method" = "OPTIONS" ]; then
        echo -e "  ${YELLOW}Checking CORS headers...${NC}"
        cors_headers=$(curl -s -I "$REGISTRY_URL$endpoint" | grep -i "access-control")
        if [ -n "$cors_headers" ]; then
            echo -e "  ${GREEN}✓ CORS headers present:${NC}"
            echo "$cors_headers" | sed 's/^/    /'
        else
            echo -e "  ${RED}✗ CORS headers missing${NC}"
            return 1
        fi
    fi
    
    echo ""
    return 0
}

# Test results tracking
TESTS_PASSED=0
TESTS_FAILED=0

# Test 1: List all servers
if test_endpoint "GET" "/v0.1/servers" "List all MCP servers" 200; then
    ((TESTS_PASSED++))
    
    # Try to get a server name from the response for subsequent tests
    SERVER_NAME=$(echo "$body" | jq -r '.[0].name' 2>/dev/null || echo "")
    if [ -n "$SERVER_NAME" ] && [ "$SERVER_NAME" != "null" ]; then
        echo -e "${GREEN}Found server: $SERVER_NAME${NC}\n"
    fi
else
    ((TESTS_FAILED++))
fi

# Test 2: Get latest version (if we found a server)
if [ -n "$SERVER_NAME" ] && [ "$SERVER_NAME" != "null" ]; then
    if test_endpoint "GET" "/v0.1/servers/$SERVER_NAME/versions/latest" "Get latest version of $SERVER_NAME" 200; then
        ((TESTS_PASSED++))
        
        # Extract version for next test
        VERSION=$(echo "$body" | jq -r '.version' 2>/dev/null || echo "")
        if [ -n "$VERSION" ] && [ "$VERSION" != "null" ]; then
            echo -e "${GREEN}Found version: $VERSION${NC}\n"
        fi
    else
        ((TESTS_FAILED++))
    fi
    
    # Test 3: Get specific version (if we found a version)
    if [ -n "$VERSION" ] && [ "$VERSION" != "null" ]; then
        if test_endpoint "GET" "/v0.1/servers/$SERVER_NAME/versions/$VERSION" "Get version $VERSION of $SERVER_NAME" 200; then
            ((TESTS_PASSED++))
        else
            ((TESTS_FAILED++))
        fi
    fi
else
    echo -e "${YELLOW}Skipping version tests (no server found in list)${NC}\n"
fi

# Test 4: CORS preflight (OPTIONS)
if test_endpoint "OPTIONS" "/v0.1/servers" "CORS preflight request" 200; then
    ((TESTS_PASSED++))
else
    ((TESTS_FAILED++))
fi

# Test 5: Health check (if available)
if test_endpoint "GET" "/health" "Health check endpoint" 200; then
    ((TESTS_PASSED++))
else
    echo -e "${YELLOW}Health endpoint not available (this is optional)${NC}\n"
fi

# Summary
echo -e "\n${YELLOW}=== Test Summary ===${NC}"
echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
if [ $TESTS_FAILED -gt 0 ]; then
    echo -e "${RED}Failed: $TESTS_FAILED${NC}"
    exit 1
else
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
fi

