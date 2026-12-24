# infra

Terraform for my AWS account, laid out as reusable **modules** plus one folder per **environment**.

```
.
├── modules/                  # Reusable building blocks (no provider config, no state)
│   ├── ec2/                  # VM: AL2023, IMDSv2, encrypted gp3, SSM access, no inbound ports
│   ├── sqs/                  # Queue + dead-letter queue, SSE, TLS-only policy
│   ├── lambda/               # Function + role + log group, optional SQS trigger
│   └── bedrock/              # Least-privilege invoke policy, optional guardrail and invocation logging
│       ├── main.tf           # Resources
│       ├── variables.tf      # Inputs
│       ├── outputs.tf        # Outputs
│       └── versions.tf       # Terraform / provider constraints
├── environments/
│   └── dev/                  # One root module (and one state) per environment
│       ├── backend.tf        # Where state lives (local now, S3 template inside)
│       ├── providers.tf      # AWS provider, region, default tags
│       ├── versions.tf       # Pinned Terraform / provider versions
│       ├── main.tf           # Wires the modules together
│       ├── variables.tf      # Environment inputs
│       ├── outputs.tf        # Useful values after apply
│       └── terraform.tfvars  # Dev values
└── src/lambdas/              # Lambda source code (zipped by Terraform)
    └── queue_processor/
```

## What dev creates

`SQS jobs queue → Lambda (queue_processor) → Bedrock Converse API`, plus a small EC2 VM.

- **SQS** `infra-dev-jobs` with a DLQ (after 3 failed attempts). Visibility timeout is 6x the Lambda timeout.
- **Lambda** `infra-dev-queue-processor` (Python 3.13, arm64) reads each message `{"prompt": "..."}`, calls Bedrock, and logs the answer. Only failed messages are retried.
- **Bedrock**: an IAM policy that allows only the models in `bedrock_model_ids`, attached to the Lambda and VM roles. A guardrail is optional (`create_guardrail = true`).
- **EC2** `infra-dev-vm` (t4g.micro) in the default VPC, with no SSH port open. Connect with Session Manager.

## Usage

Requires Terraform >= 1.10 and AWS credentials (`aws login` or a profile).

```bash
cd environments/dev
terraform init
terraform plan
terraform apply
```

Check which Bedrock models your account can use, then set `bedrock_model_ids` in `terraform.tfvars`:

```bash
aws bedrock list-inference-profiles --region us-east-1 --query 'inferenceProfileSummaries[].inferenceProfileId'
```

Try it after apply:

```bash
aws sqs send-message --queue-url "$(terraform output -raw jobs_queue_url)" --message-body '{"prompt":"Say hello in one sentence."}'
aws logs tail "$(terraform output -raw queue_processor_log_group)" --follow
aws ssm start-session --target "$(terraform output -raw dev_vm_instance_id)"
```

## Adding an environment

Copy `environments/dev` to `environments/<name>`, change `terraform.tfvars` (and the backend `key`), and run `terraform init` there. Each environment has its own state.

## Remote state

State is local for now. To share it, create a versioned S3 bucket, uncomment the block in `environments/dev/backend.tf`, and run `terraform init -migrate-state`. `use_lockfile = true` gives native S3 locking without DynamoDB.
