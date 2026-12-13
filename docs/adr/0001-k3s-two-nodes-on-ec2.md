# 0001. Kubernetes: k3s on two EC2 nodes

- Status: accepted
- Variant: `cluster = k3s-2-nodes`

## Context
The project needs a real multi-node cluster on cloud VMs, a node failure drill
and an ingress. Learner Lab cannot create IAM roles (needed by EKS) and the
credits are limited.

## Decision
Terraform creates two Ubuntu 24.04 `t3.medium` instances. The **server** lives in
the public subnet, has an Elastic IP and runs the control plane, Traefik and the
self-hosted GitHub runner. The **agent** lives in the private subnet (no public
IP, egress through a NAT gateway) and runs PostgreSQL (`nodeSelector: tier=private`).
k3s is installed by user data, not by hand.

## Alternatives
- **EKS**: managed control plane, but needs an IAM role we cannot create and costs $0.10/h extra.
- **k3s on one node**: cheaper, but no node failure drill.
- **kind/k3d locally**: Orchestration capped at half points.

## Consequences
The control plane is a single point of failure (acceptable for a course project).
The node drill drains the server node: app pods move to the agent and the app
keeps answering. The database stays on the private node.
