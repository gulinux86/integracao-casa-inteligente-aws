output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR da VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Subnets públicas (ALB, NAT)."
  value       = [for s in aws_subnet.public : s.id]
}

output "private_subnet_ids" {
  description = "Subnets privadas (tasks do ECS)."
  value       = [for s in aws_subnet.private : s.id]
}

output "nat_gateway_count" {
  description = "Quantidade de NAT gateways criados."
  value       = local.nat_count
}
