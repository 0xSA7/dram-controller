# GitHub Configuration

This directory contains GitHub-specific configuration files for the DRAM Controller project.

## Contents

### Workflows (workflows/)
- **ci.yml** - Continuous Integration pipeline
  - Runs on: Push to main/develop, Pull requests
  - Jobs: Linting, Simulation, Documentation check
  - Tools: Verilator (lint), Icarus Verilog (sim)

### Issue Templates (ISSUE_TEMPLATE/)
- **bug_report.md** - Template for bug reports
- **feature_request.md** - Template for feature requests

### Pull Request Template
- **pull_request_template.md** - Standardized PR format

## CI/CD Pipeline

The continuous integration pipeline automatically:
1. ✅ Lints all Verilog files for syntax errors
2. ✅ Compiles the entire project
3. ✅ Runs all simulation tests
4. ✅ Verifies VCD file generation
5. ✅ Checks documentation completeness
6. ✅ Uploads simulation artifacts

## Using Issue Templates

When creating an issue:
1. Click "New Issue"
2. Select template (Bug Report or Feature Request)
3. Fill in all required sections
4. Submit

## Using PR Template

When creating a pull request:
1. The template auto-populates
2. Fill in all sections
3. Check all applicable boxes
4. Link related issues
5. Submit for review

## Customization

To modify CI/CD:
1. Edit `.github/workflows/ci.yml`
2. Test locally if possible
3. Commit and push
4. Monitor Actions tab for results

## Status Badges

Add to README.md:
```markdown
![CI Status](https://github.com/YOUR_USERNAME/dram-controller/workflows/Verilog%20CI/badge.svg)
```
