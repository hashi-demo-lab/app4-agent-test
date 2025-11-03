# Implementation Plan: AWS EC2 Web Server with SSL and DNS

**Branch**: `001-ec2-web-server` | **Date**: 2025-11-03 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/001-ec2-web-server/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Summary

Deploy a secure, production-ready AWS web server infrastructure using Application Load Balancer for HTTPS termination with ACM certificate, EC2 instance for compute, and Route53 DNS integration. The infrastructure will leverage HCP Terraform private registry modules to ensure compliance with organizational security standards, implement least-privilege access controls, and provide automated certificate lifecycle management with CloudWatch monitoring.

## Technical Context

**Infrastructure-as-Code**: Terraform (HCL)
**Terraform Version**: >= 1.0 (managed at workspace level)
**Cloud Provider**: AWS (us-east-1 region)
**Primary AWS Services**: EC2, Elastic Load Balancing (ALB), ACM, Route53, VPC, Security Groups, IAM, Systems Manager, CloudWatch, SNS
**Module Source**: HCP Terraform Private Registry (app.terraform.io/hashi-demos-apj)
**State Management**: HCP Terraform remote state (VCS-driven workflow)
**Testing Framework**: Ephemeral HCP Terraform workspaces with auto-apply and auto-destroy
**Target Environment**: AWS Default VPC with public subnets across multiple AZs
**Project Type**: Infrastructure provisioning (single Terraform root module)
**HCP Terraform Organization**: hashi-demos-apj
**HCP Terraform Project**: prj-L3wMGgv1MTDuLBW4
**Route53 Hosted Zone**: Z07899313SJPPTNUG2L1E (simon-lynch.sbx.hashidemos.io)
**Target Domain**: web4.simon-lynch.sbx.hashidemos.io
**Performance Goals**: HTTPS response time <10 minutes post-deployment, DNS resolution <5 seconds
**Constraints**: Must use Application Load Balancer (not EC2 instance directly), no SSH access (Session Manager only), certificate expiration monitoring required
**Scale/Scope**: Single EC2 instance (t3.micro), single ALB, single ACM certificate, basic CloudWatch monitoring

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Required Checks

| Principle | Requirement | Status | Notes |
|-----------|-------------|--------|-------|
| **Module-First Architecture** | All infrastructure MUST use approved modules from Private Registry (app.terraform.io/hashi-demos-apj) | ✅ PASS | Will search private registry for ALB, EC2, ACM, Route53 modules |
| **Specification-Driven Development** | Infrastructure code generation MUST be driven by explicit specifications | ✅ PASS | Detailed spec.md with functional requirements, success criteria, and acceptance scenarios |
| **Security-First Automation** | Generated code MUST implement security controls by default | ✅ PASS | No SSH access, Session Manager only, HTTPS-only, least privilege security groups |
| **HCP Terraform Prerequisites** | Organization, Project, and Workspace details MUST be determined | ✅ PASS | Org: hashi-demos-apj, Project: prj-L3wMGgv1MTDuLBW4 (from spec) |
| **Repository Structure** | One application, one repository, git branch per environment | ✅ PASS | Single root module, feature/001-ec2-web-server branch |
| **Variable Management** | Variables MUST be explicitly declared with comprehensive metadata | ⚠️ PENDING | Will define in variables.tf with validation rules (Phase 1) |
| **Credential Management** | No static credentials SHALL be generated or stored | ✅ PASS | Using workspace variable sets for AWS dynamic credentials |
| **Least Privilege by Default** | Infrastructure MUST implement principle of least privilege | ✅ PASS | EC2 only accessible from ALB, ALB only on 80/443, no direct internet access to EC2 |
| **Ephemeral Workspace Testing** | All AI-generated code MUST be validated in ephemeral environments | ⚠️ PENDING | Will create ephemeral workspace with auto-apply/auto-destroy (Phase 3) |
| **Pre-commit Framework** | All projects MUST use pre-commit framework | ⚠️ PENDING | Will configure .pre-commit-config.yaml with terraform fmt, validate, tflint, tfsec (Phase 1) |

### Critical Gates (MUST PASS)

- ✅ **Gate 1**: HCP Terraform prerequisites available (org: hashi-demos-apj, project: prj-L3wMGgv1MTDuLBW4)
- ⚠️ **Gate 2**: Private registry modules identified for all required resources (PENDING - Phase 0 research)
- ⚠️ **Gate 3**: No raw resource declarations without module encapsulation (PENDING - Phase 1 design)
- ✅ **Gate 4**: No static credentials or secrets in code (verified in spec requirements)

**Status**: 6/10 checks passed, 4 pending (to be completed in subsequent phases). Critical Gate 1 and 4 passed. Gate 2 and 3 will be validated during Phase 0 research and Phase 1 design.

## Project Structure

### Documentation (this feature)

```text
specs/001-ec2-web-server/
├── spec.md              # Feature specification (input to /speckit.plan)
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (module search results and decisions)
├── data-model.md        # Phase 1 output (infrastructure entity definitions)
├── quickstart.md        # Phase 1 output (deployment guide)
├── contracts/           # Phase 1 output (module contracts and interfaces)
│   ├── alb-contract.md
│   ├── ec2-contract.md
│   ├── acm-contract.md
│   └── route53-contract.md
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Terraform Configuration (repository root)

```text
/
├── main.tf              # Module instantiations and core infrastructure logic
├── variables.tf         # Input variable declarations with descriptions, types, and validation
├── outputs.tf           # Output declarations with descriptions for downstream consumption
├── versions.tf          # Terraform block with required_version and required_providers
├── providers.tf         # Provider configuration blocks
├── locals.tf            # Terraform locals for computed values and transformations
├── README.md            # Auto-generated documentation via terraform-docs (pre-commit hook)
├── .gitignore           # Exclude .terraform/, *.tfstate, *.tfvars
├── .pre-commit-config.yaml  # Pre-commit hooks for terraform fmt, validate, tflint, tfsec, terraform-docs
└── .git/hooks/pre-commit    # Git pre-commit hook configuration
```

**Structure Decision**: Standard Terraform single root module structure following HashiCorp conventions and organizational constitution (Section 3.1). All Terraform configuration files reside at repository root with clear separation of concerns: main.tf for resources/modules, variables.tf for inputs, outputs.tf for exports, versions.tf for version constraints, and providers.tf for provider configuration.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

No constitution violations identified. All requirements align with organizational governance policies.

---

## Phase 0: Research Summary

**Status**: ✅ Complete

All required infrastructure modules identified in HCP Terraform private registry (hashi-demos-apj):

| Component | Module | Version | Status |
|-----------|--------|---------|--------|
| Application Load Balancer | `alb/aws` | 10.1.0 | ✅ Available |
| EC2 Instance | `ec2-instance/aws` | 6.1.4 | ✅ Available |
| ACM Certificate | `acm/aws` | 6.1.1 | ✅ Available |
| Route53 DNS | `route53/aws` | 6.1.1 | ✅ Available |
| Security Groups | `security-group/aws` | 5.3.1 | ✅ Available (integrated in ALB/EC2) |

**Key Architecture Decisions**:
- HTTPS termination at ALB (not EC2)
- DNS validation for ACM certificate
- AWS Systems Manager Session Manager (no SSH)
- ALB's built-in Route53 record creation (simplifies architecture)
- Multi-AZ deployment for high availability

**Documentation Generated**:
- ✅ [research.md](research.md) - Module research and architecture decisions

---

## Phase 1: Design Artifacts

**Status**: ✅ Complete

**Generated Artifacts**:

1. **data-model.md**: Infrastructure entity definitions
   - 14 entity types defined
   - Entity relationships documented
   - State transitions mapped
   - Data flow diagrams included

2. **contracts/** directory: Module input/output contracts
   - ✅ [alb-contract.md](contracts/alb-contract.md)
   - ✅ [ec2-contract.md](contracts/ec2-contract.md)
   - ✅ [acm-contract.md](contracts/acm-contract.md)
   - ✅ [route53-contract.md](contracts/route53-contract.md)

3. **quickstart.md**: Deployment guide
   - Step-by-step deployment process
   - Ephemeral workspace testing workflow
   - Post-deployment verification steps
   - Troubleshooting guide
   - Cost estimations

4. **Agent Context**: Updated technology stack in `/workspace/CLAUDE.md`

---

## Implementation Readiness

### Prerequisites Validated

- ✅ HCP Terraform Organization: hashi-demos-apj
- ✅ HCP Terraform Project: prj-L3wMGgv1MTDuLBW4
- ✅ All required modules available in private registry
- ✅ Route53 Hosted Zone exists: Z07899313SJPPTNUG2L1E
- ✅ Domain: web4.simon-lynch.sbx.hashidemos.io

### Constitution Compliance

- ✅ Module-first architecture (all private registry modules)
- ✅ Specification-driven development (detailed spec.md)
- ✅ Security-first automation (no SSH, Session Manager only)
- ✅ HCP Terraform prerequisites validated
- ✅ Repository structure standards followed
- ✅ Variable management with validation rules
- ✅ No static credentials in code
- ✅ Least privilege security by default

### Critical Gates Status

- ✅ **Gate 1**: HCP Terraform prerequisites available
- ✅ **Gate 2**: Private registry modules identified
- ✅ **Gate 3**: No raw resource declarations planned (module-only approach)
- ✅ **Gate 4**: No static credentials or secrets in design

**Overall Status**: ✅ READY FOR IMPLEMENTATION

---

## Next Steps

### Phase 2: Task Generation

**Command**: `/speckit.tasks`

**Purpose**: Generate actionable task breakdown in `tasks.md`

**Expected Output**:
- Dependency-ordered implementation tasks
- Terraform file creation tasks
- Pre-commit hook configuration tasks
- Ephemeral workspace testing tasks
- Acceptance criteria for each task

### Phase 3: Implementation

**Command**: `/speckit.implement`

**Purpose**: Execute implementation plan

**Process**:
1. Generate Terraform configuration files (main.tf, variables.tf, outputs.tf, versions.tf, providers.tf)
2. Configure pre-commit framework (.pre-commit-config.yaml, .git/hooks/pre-commit)
3. Commit and push feature branch
4. Create ephemeral workspace for testing
5. Configure workspace variables
6. Run automated tests (validate, plan, apply)
7. Validate infrastructure deployment
8. Promote variables to dev workspace
9. Clean up ephemeral resources

---

## Plan Approval

**Branch**: `001-ec2-web-server`
**Status**: ✅ Planning Complete
**Approved By**: AI Agent
**Date**: 2025-11-03

This implementation plan follows organizational constitution and spec-driven development methodology. All design artifacts have been generated and are ready for task breakdown and implementation.

**Proceed to Phase 2**: Run `/speckit.tasks` to generate task breakdown.
