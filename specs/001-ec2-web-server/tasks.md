# Tasks: AWS EC2 Web Server with SSL and DNS

**Input**: Design documents from `/specs/001-ec2-web-server/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Organization**: Tasks are grouped by user story to enable independent implementation and validation of each infrastructure component.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Infrastructure project**: Terraform configuration files at repository root
- **Documentation**: specs/001-ec2-web-server/
- **Configuration**: .pre-commit-config.yaml, .gitignore at repository root

---

## Phase 1: Setup (Project Initialization)

**Purpose**: Initialize Terraform project structure and development tooling

- [ ] T001 Create .gitignore file at /workspace/.gitignore with Terraform-specific exclusions
- [ ] T002 [P] Install pre-commit framework if not already present
- [ ] T003 [P] Create .pre-commit-config.yaml at /workspace/.pre-commit-config.yaml with terraform hooks
- [ ] T004 Configure .git/hooks/pre-commit at /workspace/.git/hooks/pre-commit to use pre-commit framework

---

## Phase 2: Foundational (Core Terraform Configuration)

**Purpose**: Core Terraform configuration that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No infrastructure provisioning can begin until this phase is complete

- [ ] T005 Create versions.tf at /workspace/versions.tf with Terraform and provider version constraints
- [ ] T005a Add cloud block to versions.tf at /workspace/versions.tf for HCP Terraform workspace integration with organization hashi-demos-apj
- [ ] T006 [P] Create providers.tf at /workspace/providers.tf with AWS provider configuration
- [ ] T007 [P] Create locals.tf at /workspace/locals.tf with common tags and computed values
- [ ] T008 [P] Add VPC data source in main.tf at /workspace/main.tf for default VPC lookup
- [ ] T009 [P] Add subnets data source in main.tf at /workspace/main.tf for multi-AZ subnet discovery
- [ ] T010 Create variables.tf at /workspace/variables.tf with infrastructure input variable declarations
- [ ] T011 [P] Create outputs.tf at /workspace/outputs.tf with infrastructure output declarations (scaffolding)

**Checkpoint**: Foundation ready - infrastructure provisioning can now begin

---

## Phase 3: User Story 1 - Deploy Secure Web Server (Priority: P1) 🎯 MVP

**Goal**: Provision a secure web server accessible over HTTPS with valid SSL certificate via Application Load Balancer

**Independent Test**: Deploy infrastructure and verify HTTPS connectivity delivers a secure, accessible web server with encrypted connections

### Implementation for User Story 1

- [ ] T012 [US1] Add ACM certificate module declaration in main.tf at /workspace/main.tf with DNS validation
- [ ] T013 [US1] Configure ACM module inputs for domain web4.simon-lynch.sbx.hashidemos.io and Route53 zone Z07899313SJPPTNUG2L1E
- [ ] T014 [US1] Add ACM certificate ARN output to outputs.tf at /workspace/outputs.tf
- [ ] T015 [P] [US1] Create EC2 user data script as local in locals.tf at /workspace/locals.tf for Nginx installation
- [ ] T016 [US1] Add EC2 instance module declaration in main.tf at /workspace/main.tf with Session Manager IAM profile
- [ ] T017 [US1] Configure EC2 module inputs for t3.micro instance type, subnet placement, and security group ingress from ALB
- [ ] T018 [US1] Add EC2 instance outputs to outputs.tf at /workspace/outputs.tf (instance ID, private IP, security group ID)
- [ ] T019 [US1] Add ALB module declaration in main.tf at /workspace/main.tf with HTTPS listener and target group
- [ ] T020 [US1] Configure ALB module HTTP listener in main.tf to redirect HTTP port 80 to HTTPS port 443 with 301 status
- [ ] T021 [US1] Configure ALB module HTTPS listener in main.tf with ACM certificate ARN and forward to target group
- [ ] T022 [US1] Configure ALB target group in main.tf with EC2 instance ID and health check defaults
- [ ] T023 [US1] Configure ALB security group ingress rules in main.tf to allow HTTP (80) and HTTPS (443) from internet
- [ ] T024 [US1] Configure ALB security group egress rules in main.tf to allow HTTP (80) to EC2 security group
- [ ] T025 [US1] Add ALB outputs to outputs.tf at /workspace/outputs.tf (DNS name, ARN, security group ID)
- [ ] T026 [US1] Add required input variables to variables.tf for domain name, hosted zone ID, AWS region, instance type
- [ ] T027 [US1] Add validation rules to variables.tf for domain name and hosted zone ID format

**Checkpoint**: At this point, User Story 1 should be fully functional - secure web server accessible via HTTPS through ALB

---

## Phase 4: User Story 2 - Configure DNS Resolution (Priority: P2)

**Goal**: Create DNS record mapping domain name to web server IP address

**Independent Test**: Verify DNS resolution returns correct ALB DNS name and domain is accessible via browser

### Implementation for User Story 2

- [ ] T028 [US2] Configure Route53 record creation in ALB module in main.tf at /workspace/main.tf using route53_records parameter
- [ ] T029 [US2] Add Route53 record configuration for web4.simon-lynch.sbx.hashidemos.io pointing to ALB
- [ ] T030 [US2] Add DNS name output to outputs.tf at /workspace/outputs.tf showing fully qualified domain name

**Checkpoint**: At this point, User Stories 1 AND 2 should both work - web server accessible via custom domain name

---

## Phase 5: User Story 3 - Validate SSL Certificate (Priority: P3)

**Goal**: Ensure ACM certificate is automatically validated and certificate expiration is monitored

**Independent Test**: Verify ACM certificate status is ISSUED and CloudWatch alarm is configured for expiration monitoring

### Implementation for User Story 3

- [ ] T031 [P] [US3] Create CloudWatch alarm resource in main.tf at /workspace/main.tf for certificate expiration monitoring
- [ ] T032 [P] [US3] Configure CloudWatch alarm to monitor ACM DaysToExpiry metric with 30-day threshold
- [ ] T033 [P] [US3] Create SNS topic resource in main.tf at /workspace/main.tf for certificate expiration notifications
- [ ] T034 [US3] Link CloudWatch alarm actions to SNS topic ARN in main.tf
- [ ] T035 [US3] Add CloudWatch alarm and SNS topic outputs to outputs.tf at /workspace/outputs.tf
- [ ] T036 [US3] Add CloudWatch alarm configuration variables to variables.tf (threshold, evaluation periods)

**Checkpoint**: All user stories should now be independently functional - secure web server with DNS and certificate monitoring

---

## Phase 6: Testing & Deployment

**Purpose**: Validate infrastructure in ephemeral HCP Terraform workspace

- [ ] T037 Run terraform fmt at /workspace to format all Terraform configuration files
- [ ] T038 Run pre-commit run --all-files at /workspace to validate configuration quality
- [ ] T039 Commit Terraform configuration to feature/001-ec2-web-server branch with descriptive message
- [ ] T040 Push feature/001-ec2-web-server branch to remote repository
- [ ] T041 Create ephemeral HCP Terraform workspace named test-web-server-<timestamp> in hashi-demos-apj organization
- [ ] T042 Connect ephemeral workspace to feature/001-ec2-web-server branch with VCS integration
- [ ] T043 Configure ephemeral workspace with auto-apply enabled and auto-destroy after 2 hours
- [ ] T044 Create workspace variables for aws_region, domain_name, hosted_zone_id, instance_type in ephemeral workspace
- [ ] T045 Trigger Terraform run in ephemeral workspace (auto-applies after successful plan)
- [ ] T046 Monitor run status and verify ACM certificate validation completes successfully
- [ ] T047 Verify ALB target group health checks show healthy status
- [ ] T048 Test HTTPS access to https://web4.simon-lynch.sbx.hashidemos.io returns HTTP 200
- [ ] T049 Test HTTP redirect from http://web4.simon-lynch.sbx.hashidemos.io returns HTTP 301 to HTTPS
- [ ] T050 Verify DNS resolution for web4.simon-lynch.sbx.hashidemos.io returns ALB DNS name
- [ ] T051 Verify Session Manager connectivity to EC2 instance (no SSH port 22 required)
- [ ] T052 Verify CloudWatch alarm is configured and in OK state
- [ ] T053 Promote workspace variables to dev workspace after successful validation
- [ ] T054 Delete ephemeral workspace after validation (or allow auto-destroy after 2 hours)

**Checkpoint**: Infrastructure validated in ephemeral environment, ready for dev deployment

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Final improvements and documentation

- [ ] T055 [P] Update README.md at /workspace/README.md with terraform-docs auto-generated content via pre-commit
- [ ] T056 [P] Verify all security requirements met (no SSH, HTTPS-only, least privilege security groups)
- [ ] T057 [P] Validate all functional requirements from spec.md are implemented
- [ ] T058 Run quickstart.md validation steps from /workspace/specs/001-ec2-web-server/quickstart.md
- [ ] T059 Review and update CLAUDE.md at /workspace/CLAUDE.md with project changes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all infrastructure provisioning
- **User Stories (Phase 3-5)**: All depend on Foundational phase completion
  - User Story 1 (P1): Can start after Foundational - Independent
  - User Story 2 (P2): Depends on User Story 1 (requires ALB DNS name)
  - User Story 3 (P3): Depends on User Story 1 (requires ACM certificate ARN)
- **Testing (Phase 6)**: Depends on all desired user stories being complete
- **Polish (Phase 7)**: Depends on successful testing completion

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Depends on User Story 1 (ALB must exist for Route53 alias record)
- **User Story 3 (P3)**: Depends on User Story 1 (ACM certificate must exist for monitoring)

### Within Each User Story

**User Story 1**:
1. ACM certificate (T012-T014) must be created first (DNS validation takes time)
2. EC2 instance (T015-T018) can be created in parallel with ACM
3. ALB (T019-T025) depends on both ACM certificate ARN and EC2 instance ID
4. Variables and outputs (T026-T027) can be added anytime

**User Story 2**:
1. Route53 record (T028-T030) depends on ALB DNS name from User Story 1

**User Story 3**:
1. CloudWatch alarm and SNS topic (T031-T036) depend on ACM certificate ARN from User Story 1
2. CloudWatch alarm (T031-T032) and SNS topic (T033) can be created in parallel

### Parallel Opportunities

- Within Setup (Phase 1): T002, T003 can run in parallel
- Within Foundational (Phase 2): T006, T007, T008, T009, T011 can run in parallel after T005
- Within User Story 1: T015 (EC2 user data) can be created in parallel with T012-T014 (ACM)
- Within User Story 3: T031-T032 (CloudWatch) and T033 (SNS) can run in parallel
- Within Polish (Phase 7): T055, T056, T057 can run in parallel

---

## Parallel Example: User Story 1

```bash
# After Foundational phase completes, start User Story 1:

# Parallel group 1 - ACM and EC2 user data can be created simultaneously:
Task: "Add ACM certificate module declaration in main.tf" (T012-T014)
Task: "Create EC2 user data script in locals.tf" (T015)

# Sequential - EC2 module depends on user data being defined:
Task: "Add EC2 instance module declaration in main.tf" (T016-T018)

# Sequential - ALB depends on both ACM certificate ARN and EC2 instance ID:
Task: "Add ALB module declaration in main.tf" (T019-T025)

# Parallel - Variables can be added anytime:
Task: "Add required input variables to variables.tf" (T026-T027)
```

---

## Parallel Example: User Story 3

```bash
# CloudWatch alarm and SNS topic can be created simultaneously:
Task: "Create CloudWatch alarm resource in main.tf" (T031-T032)
Task: "Create SNS topic resource in main.tf" (T033)

# Sequential - Link alarm to SNS topic:
Task: "Link CloudWatch alarm actions to SNS topic ARN" (T034)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all infrastructure)
3. Complete Phase 3: User Story 1 (secure web server with HTTPS)
4. Complete Phase 6: Testing (ephemeral workspace validation)
5. **STOP and VALIDATE**: Test User Story 1 independently
6. Deploy to dev environment if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP - secure HTTPS web server!)
3. Add User Story 2 → Test independently → Deploy/Demo (custom domain name)
4. Add User Story 3 → Test independently → Deploy/Demo (certificate monitoring)
5. Each story adds value without breaking previous stories

### Sequential Implementation (Single Developer)

With one developer working sequentially:

1. Complete Setup + Foundational together (T001-T011)
2. Implement User Story 1 completely (T012-T027) → Test
3. Implement User Story 2 completely (T028-T030) → Test
4. Implement User Story 3 completely (T031-T036) → Test
5. Complete Testing phase (T037-T054) → Validate
6. Complete Polish phase (T055-T059) → Finalize

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each logical group of tasks
- Stop at any checkpoint to validate infrastructure independently
- HCP Terraform VCS workflow handles terraform init and backend configuration automatically
- No static credentials in code - use workspace variable sets for AWS credentials
- All infrastructure resources use private registry modules per constitution
- Session Manager for EC2 access (no SSH port 22)
- HTTPS-only traffic (HTTP redirects to HTTPS with 301 status)

---

## Total Task Summary

- **Total Tasks**: 60
- **Setup Phase**: 4 tasks
- **Foundational Phase**: 8 tasks
- **User Story 1 (P1)**: 16 tasks
- **User Story 2 (P2)**: 3 tasks
- **User Story 3 (P3)**: 6 tasks
- **Testing & Deployment**: 18 tasks
- **Polish**: 5 tasks

### Tasks Per User Story

- **User Story 1 (Deploy Secure Web Server)**: 16 tasks - ACM certificate, EC2 instance, ALB with HTTPS
- **User Story 2 (Configure DNS Resolution)**: 3 tasks - Route53 record creation
- **User Story 3 (Validate SSL Certificate)**: 6 tasks - Certificate monitoring with CloudWatch and SNS

### Parallel Opportunities Identified

- Setup: 2 parallel opportunities (pre-commit installation, config file creation)
- Foundational: 5 parallel opportunities (providers, locals, data sources, outputs)
- User Story 1: 2 parallel opportunities (ACM + user data creation)
- User Story 3: 2 parallel opportunities (CloudWatch + SNS topic creation)
- Polish: 3 parallel opportunities (README, security validation, requirements check)

### Suggested MVP Scope

**Minimum Viable Product**: User Story 1 only (T001-T005a, T006-T027 + T037-T054)

This delivers:
- Secure HTTPS web server accessible via ALB
- Valid SSL certificate with DNS validation
- No SSH access (Session Manager only)
- HTTP to HTTPS redirect
- Health checks and high availability

Additional features (User Stories 2 and 3) can be added incrementally after MVP validation.
