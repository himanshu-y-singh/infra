variable "name" {
  description = "Name for the instance and its related resources."
  type        = string
}

variable "vpc_id" {
  description = "VPC the security group is created in."
  type        = string
}

variable "subnet_id" {
  description = "Subnet to launch the instance in."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type. Must match the AMI architecture (t4g/m7g = arm64, t3/m7i = x86_64)."
  type        = string
  default     = "t4g.micro"
}

variable "ami_id" {
  description = "Explicit AMI ID. Null uses the latest AMI from ami_ssm_parameter."
  type        = string
  default     = null
}

variable "ami_ssm_parameter" {
  description = "SSM public parameter that resolves to an AMI ID, used when ami_id is null."
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB."
  type        = number
  default     = 20
}

variable "associate_public_ip_address" {
  description = "Give the instance a public IP. Needed in a public subnet without NAT for SSM to reach AWS."
  type        = bool
  default     = true
}

variable "key_name" {
  description = "Optional EC2 key pair for SSH. Prefer SSM Session Manager and leave this null."
  type        = string
  default     = null
}

variable "enable_ssm" {
  description = "Attach AmazonSSMManagedInstanceCore so you can connect with Session Manager."
  type        = bool
  default     = true
}

variable "ingress_rules" {
  description = "Inbound rules for the security group. Empty by default (no inbound access)."
  type = list(object({
    description = string
    protocol    = string
    from_port   = number
    to_port     = number
    cidr_ipv4   = string
  }))
  default = []
}

variable "additional_security_group_ids" {
  description = "Extra security groups to attach to the instance."
  type        = list(string)
  default     = []
}

variable "policy_arns" {
  description = "Extra IAM policies for the instance role, as a map of static key => policy ARN."
  type        = map(string)
  default     = {}
}

variable "user_data" {
  description = "Cloud-init / shell script run on first boot."
  type        = string
  default     = null
}

variable "detailed_monitoring" {
  description = "Enable 1-minute CloudWatch metrics (extra cost)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
