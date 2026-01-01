#!/bin/bash
#
# electron-to-swift.sh - Project analysis and setup script
# Part of electron-to-swift skill
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'
BOLD='\033[1m'

# Output helpers
info() { echo -e "${BLUE}ℹ${NC} $1"; }
success() { echo -e "${GREEN}✓${NC} $1"; }
warn() { echo -e "${YELLOW}⚠${NC} $1"; }
error() { echo -e "${RED}✗${NC} $1"; }
header() { echo -e "\n${BOLD}${WHITE}$1${NC}"; }

# Usage
usage() {
    cat << EOF
Usage: electron-to-swift.sh <command> [options]

Commands:
  analyze <path>              Analyze Electron project structure
  setup <source> <output>     Setup Swift project with copied artifacts
  inventory <path>            List all specs and their status

Options:
  --name <name>              Swift project name (for setup)
  --json                     Output as JSON (for analyze)
  -h, --help                 Show this help

Examples:
  electron-to-swift.sh analyze ./my-electron-app
  electron-to-swift.sh setup ./my-electron-app ~/swift-projects/MyApp --name MyApp
  electron-to-swift.sh inventory ./my-electron-app
EOF
    exit 0
}

# Find constitution.md
find_constitution() {
    local path="$1"
    local locations=(
        ".specify/memory/constitution.md"
        ".specify/constitution.md"
        "constitution.md"
    )
    
    for loc in "${locations[@]}"; do
        if [[ -f "$path/$loc" ]]; then
            echo "$loc"
            return 0
        fi
    done
    
    # Search
    find "$path" -name "constitution.md" -type f 2>/dev/null | head -1 | sed "s|$path/||"
}

# Find specs directory
find_specs() {
    local path="$1"
    local locations=(
        "specs"
        ".specify/specs"
        ".specify/features"
    )
    
    for loc in "${locations[@]}"; do
        if [[ -d "$path/$loc" ]]; then
            echo "$loc"
            return 0
        fi
    done
    
    echo ""
}

# Count features
count_features() {
    local specs_path="$1"
    find "$specs_path" -maxdepth 1 -type d -name "[0-9]*" 2>/dev/null | wc -l | tr -d ' '
}

# Analyze command
cmd_analyze() {
    local path="$1"
    local json_output=false
    
    [[ "$2" == "--json" ]] && json_output=true
    
    if [[ ! -d "$path" ]]; then
        error "Directory not found: $path"
        exit 1
    fi
    
    # Expand to absolute path
    path="$(cd "$path" && pwd)"
    
    # Find structure
    local constitution=$(find_constitution "$path")
    local specs_dir=$(find_specs "$path")
    local feature_count=0
    local has_specify=false
    local has_templates=false
    local has_scripts=false
    
    [[ -d "$path/.specify" ]] && has_specify=true
    [[ -d "$path/.specify/templates" ]] && has_templates=true
    [[ -d "$path/.specify/scripts" ]] && has_scripts=true
    
    if [[ -n "$specs_dir" ]]; then
        feature_count=$(count_features "$path/$specs_dir")
    fi
    
    # Count spec files
    local spec_count=$(find "$path/$specs_dir" -name "spec.md" 2>/dev/null | wc -l | tr -d ' ')
    local plan_count=$(find "$path/$specs_dir" -name "plan.md" 2>/dev/null | wc -l | tr -d ' ')
    local task_count=$(find "$path/$specs_dir" -name "tasks.md" 2>/dev/null | wc -l | tr -d ' ')
    local data_count=$(find "$path/$specs_dir" -name "data-model.md" 2>/dev/null | wc -l | tr -d ' ')
    
    if $json_output; then
        cat << EOF
{
  "path": "$path",
  "constitution": "$constitution",
  "specs_directory": "$specs_dir",
  "feature_count": $feature_count,
  "has_specify_dir": $has_specify,
  "has_templates": $has_templates,
  "has_scripts": $has_scripts,
  "files": {
    "spec": $spec_count,
    "plan": $plan_count,
    "tasks": $task_count,
    "data_model": $data_count
  }
}
EOF
    else
        header "Electron Project Analysis"
        echo ""
        info "Path: $path"
        echo ""
        
        header "Structure"
        [[ -n "$constitution" ]] && success "Constitution: $constitution" || warn "Constitution: not found"
        [[ -n "$specs_dir" ]] && success "Specs: $specs_dir/ ($feature_count features)" || error "Specs: not found"
        $has_specify && success ".specify/ directory exists" || warn ".specify/ directory not found"
        $has_templates && success "Templates: .specify/templates/" || info "No templates"
        $has_scripts && success "Scripts: .specify/scripts/" || info "No scripts"
        
        header "Spec Files"
        echo "  spec.md:       $spec_count"
        echo "  plan.md:       $plan_count"
        echo "  tasks.md:      $task_count"
        echo "  data-model.md: $data_count"
        
        if [[ -n "$specs_dir" && $feature_count -gt 0 ]]; then
            header "Features"
            for dir in "$path/$specs_dir"/[0-9]*/; do
                if [[ -d "$dir" ]]; then
                    local name=$(basename "$dir")
                    local files=""
                    [[ -f "$dir/spec.md" ]] && files+="spec "
                    [[ -f "$dir/plan.md" ]] && files+="plan "
                    [[ -f "$dir/tasks.md" ]] && files+="tasks "
                    [[ -f "$dir/data-model.md" ]] && files+="data "
                    echo -e "  ${CYAN}$name${NC}: $files"
                fi
            done
        fi
        
        echo ""
    fi
}

# Setup command
cmd_setup() {
    local source="$1"
    local output="$2"
    local name="${3:-SwiftApp}"
    
    if [[ ! -d "$source" ]]; then
        error "Source directory not found: $source"
        exit 1
    fi
    
    source="$(cd "$source" && pwd)"
    
    # Analyze source
    local constitution=$(find_constitution "$source")
    local specs_dir=$(find_specs "$source")
    local feature_count=0
    
    if [[ -n "$specs_dir" ]]; then
        feature_count=$(count_features "$source/$specs_dir")
    fi
    
    header "Setting up Swift project: $name"
    echo ""
    
    # Create output directory
    mkdir -p "$output"
    output="$(cd "$output" && pwd)"
    success "Created: $output"
    
    # Initialize git
    cd "$output"
    if [[ ! -d ".git" ]]; then
        git init --quiet
        success "Initialized git repository"
    fi
    
    # Copy .specify if exists
    if [[ -d "$source/.specify" ]]; then
        [[ -d ".specify" ]] && mv ".specify" ".specify.backup.$(date +%s)"
        cp -r "$source/.specify" ".specify"
        success "Copied .specify/ (constitution, templates, scripts)"
    fi
    
    # Copy specs
    if [[ -n "$specs_dir" ]]; then
        [[ -d "specs" ]] && mv "specs" "specs.backup.$(date +%s)"
        cp -r "$source/$specs_dir" "specs"
        local md_count=$(find "specs" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        success "Copied specs/ ($md_count markdown files)"
    fi
    
    # Create reference file
    cat > "ELECTRON_SOURCE_REF.md" << EOF
# Electron Source Reference

## Original Project
\`\`\`
$source
\`\`\`

## Migration Date
$(date '+%Y-%m-%d %H:%M:%S')

## Structure
- Constitution: \`${constitution:-"N/A"}\`
- Specs: \`specs/\` ($feature_count features)

## Features
$(for f in "$source/$specs_dir"/[0-9]*/; do [[ -d "$f" ]] && echo "- $(basename "$f")"; done)

## Usage
Reference original source for logic understanding.
Do NOT copy patterns - translate to Swift idioms.
EOF
    success "Created ELECTRON_SOURCE_REF.md"
    
    # Create ADAPT_PROMPT.md
    cat > "ADAPT_PROMPT.md" << 'EOF'
# Swift Adaptation Task

Transform all specs in `specs/` for native Swift/SwiftUI.

## For Each Feature

1. **spec.md** - PRESERVE requirements, ADD Swift notes
2. **plan.md** - TRANSFORM to Swift architecture
3. **data-model.md** - CONVERT TypeScript → Swift types
4. **tasks.md** - REGENERATE for Swift
5. **contracts/** - CONVERT to Swift protocols
6. **CREATE** swift-mapping.md per feature

## Key Translations
- BrowserWindow → NSWindow/UIWindow
- ipcMain/Renderer → Combine/NotificationCenter
- localStorage → UserDefaults/@AppStorage
- IndexedDB → SwiftData
- fs → FileManager
- fetch → URLSession
- React/Vue → SwiftUI

## Completion
Output "ADAPTATION_COMPLETE" when done.
EOF
    success "Created ADAPT_PROMPT.md"
    
    # Create IMPLEMENT_PROMPT.md
    cat > "IMPLEMENT_PROMPT.md" << EOF
# Swift Implementation Task

## Project: $name
Platform: iOS 17+ / macOS 14+

## Loop
1. Find: \`grep -r "^- \[ \]" specs/*/tasks.md | head -1\`
2. Read: spec.md, plan.md, swift-mapping.md
3. Implement: SwiftUI + @Observable + async/await
4. Test: Unit tests + previews
5. Complete: \`- [x] Task\` + commit
6. Output: "TASK_COMPLETE" or "ALL_TASKS_COMPLETE"

## Standards
- SwiftUI for views
- @Observable for state
- async/await for async
- MVVM architecture
- No force unwraps
EOF
    success "Created IMPLEMENT_PROMPT.md"
    
    # Create CONSTITUTION_UPDATE.md
    cat > "CONSTITUTION_UPDATE.md" << 'EOF'
# Swift Constitution Additions

## Platform Target
- Native Swift (from Electron.js)
- iOS 17.0+ / macOS 14.0+
- Universal app

## Technical Principles
- SwiftUI + MVVM
- @Observable for state
- SwiftData for persistence
- async/await + actors
- Protocol-oriented design
- SwiftLint enforcement
- 80%+ test coverage
EOF
    success "Created CONSTITUTION_UPDATE.md"
    
    header "Setup Complete"
    echo ""
    echo "Project: $output"
    echo ""
    echo "Next steps:"
    echo "  1. cd $output"
    echo "  2. Review ADAPT_PROMPT.md"
    echo "  3. Run adaptation (manually or with Ralph Wiggum)"
    echo ""
}

# Inventory command
cmd_inventory() {
    local path="$1"
    
    if [[ ! -d "$path" ]]; then
        error "Directory not found: $path"
        exit 1
    fi
    
    path="$(cd "$path" && pwd)"
    local specs_dir=$(find_specs "$path")
    
    if [[ -z "$specs_dir" ]]; then
        error "No specs directory found"
        exit 1
    fi
    
    header "Spec Inventory: $specs_dir/"
    echo ""
    
    printf "%-30s %-6s %-6s %-6s %-6s %-8s\n" "Feature" "Spec" "Plan" "Tasks" "Data" "Status"
    printf "%-30s %-6s %-6s %-6s %-6s %-8s\n" "-------" "----" "----" "-----" "----" "------"
    
    for dir in "$path/$specs_dir"/[0-9]*/; do
        if [[ -d "$dir" ]]; then
            local name=$(basename "$dir")
            local has_spec="○" has_plan="○" has_tasks="○" has_data="○"
            local status="partial"
            
            [[ -f "$dir/spec.md" ]] && has_spec="✓"
            [[ -f "$dir/plan.md" ]] && has_plan="✓"
            [[ -f "$dir/tasks.md" ]] && has_tasks="✓"
            [[ -f "$dir/data-model.md" ]] && has_data="✓"
            
            if [[ "$has_spec" == "✓" && "$has_plan" == "✓" && "$has_tasks" == "✓" ]]; then
                status="complete"
            elif [[ "$has_spec" == "✓" ]]; then
                status="spec-only"
            else
                status="minimal"
            fi
            
            printf "%-30s %-6s %-6s %-6s %-6s %-8s\n" "$name" "$has_spec" "$has_plan" "$has_tasks" "$has_data" "$status"
        fi
    done
    
    echo ""
}

# Main
main() {
    local cmd="${1:-}"
    shift || true
    
    case "$cmd" in
        analyze)
            cmd_analyze "$@"
            ;;
        setup)
            local source="${1:-}"
            local output="${2:-}"
            local name="SwiftApp"
            shift 2 || true
            while [[ $# -gt 0 ]]; do
                case "$1" in
                    --name) name="$2"; shift 2 ;;
                    *) shift ;;
                esac
            done
            cmd_setup "$source" "$output" "$name"
            ;;
        inventory)
            cmd_inventory "$@"
            ;;
        -h|--help|help)
            usage
            ;;
        *)
            usage
            ;;
    esac
}

main "$@"
