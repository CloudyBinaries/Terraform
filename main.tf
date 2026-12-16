provider "aws" {
  region  = "us-east-1"
  profile = "ahmed atef"

}

# VPC 
# 6 subnets - [2 public - 4 private]
# Nat Gateway 
# 2 elastic IP
# 2 route tables [1 for puplic - 1 for private]
# 1 Internet Gateway
# * Security Groups
#    -> 1 for public ec2 instances -- only allow ssh
#    -> 1 for private ec2 instances -- only allow http from load balancer & ssh from public ec2 instances
#    -> 1 for RDS instances -- only allow mysql from private ec2 instances
# 1 S3 bucket [for code]
# 4 ec2 instances [2 public - 2 private]
# 2 RDS Servers ! 
# 1 load balancer 

# VPC creation : --------------------------------------------------#
resource "aws_vpc" "main" {
  cidr_block         = "172.16.0.0/16"
  enable_dns_support = true
  tags = {
    Name = "main-vpc"
  }
}
# -----------------------------------------------------------------#

# Public Subnets creation : ---------------------------------------#
resource "aws_subnet" "public_subnet_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.1.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name = "public-subnet-1"
  }
}

# Public Subnets creation :
resource "aws_subnet" "public_subnet_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.2.0/24"
  availability_zone = "us-east-1b"
  tags = {
    Name = "public-subnet-2"
  }
}

# -----------------------------------------------------------------#

# private Subnets creation : --------------------------------------# 
resource "aws_subnet" "private_subnet_9" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.3.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name = "private-subnet-9"
  }
}

resource "aws_subnet" "private_subnet_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.4.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name = "private-subnet-1"
  }
}

# private Subnets creation :
resource "aws_subnet" "private_subnet_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.5.0/24"
  availability_zone = "us-east-1b"
  tags = {
    Name = "private-subnet-2"
  }
}

# private Subnets creation :
resource "aws_subnet" "private_subnet_3" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "172.16.6.0/24"
  availability_zone = "us-east-1b"
  tags = {
    Name = "private-subnet-3"
  }
}

# ------------------------------------------------------------------#

# Internet Gateway creation : ------------------------------------#
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "main-igw"
  }
}
# -----------------------------------------------------------------# 

# nat gateway creation : -------------------------------------------#
# create elastic IP for nat gateway first
resource "aws_eip" "nat_eip" {
  tags = {
    Name = "nat-eip"
  }
}

resource "aws_nat_gateway" "nat_gateway" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.public_subnet_1.id
  tags = {
    Name = "nat-gateway"
  }
}
# -----------------------------------------------------------------#

# route tables creation : -----------------------------------------#
# public route table creation
resource "aws_route_table" "public_route_table" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  route {
    cidr_block = "172.16.0.0/16"
    gateway_id = "local"
  }

  tags = {
    Name = "public-route-table"
  }
}

# private route table creation
resource "aws_route_table" "private_route_table" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "private-route-table"
  }

  route {
    cidr_block = "172.16.0.0/16"
    gateway_id = "local"
  }

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gateway.id
  }

  depends_on = [aws_nat_gateway.nat_gateway]
}

# associate public route table with public subnets 
resource "aws_route_table_association" "public_subnets" {
  subnet_id      = aws_subnet.public_subnet_1.id
  route_table_id = aws_route_table.public_route_table.id
}

resource "aws_route_table_association" "public_subnets_2" {
  subnet_id      = aws_subnet.public_subnet_2.id
  route_table_id = aws_route_table.public_route_table.id
}

# associate private route table with private subnets
resource "aws_route_table_association" "private_subnets" {
  subnet_id      = aws_subnet.private_subnet_9.id
  route_table_id = aws_route_table.private_route_table.id
}

resource "aws_route_table_association" "private_subnets_1" {
  subnet_id      = aws_subnet.private_subnet_1.id
  route_table_id = aws_route_table.private_route_table.id
}

resource "aws_route_table_association" "private_subnets_2" {
  subnet_id      = aws_subnet.private_subnet_2.id
  route_table_id = aws_route_table.private_route_table.id
}

resource "aws_route_table_association" "private_subnets_3" {
  subnet_id      = aws_subnet.private_subnet_3.id
  route_table_id = aws_route_table.private_route_table.id
}

# -----------------------------------------------------------------#

# creating security groups : -------------------------------------#

# 1 - public ec2 instances -- only allow ssh

resource "aws_security_group" "public_ec2_sg" {
  name        = "public-ec2-sg"
  description = "Allow SSH access to public EC2 instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "public-ec2-sg"
  }
}

# Inbound: SSH
resource "aws_vpc_security_group_ingress_rule" "public_ec2_ssh" {
  security_group_id = aws_security_group.public_ec2_sg.id

  description = "Allow SSH from any IP"
  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

# Outbound: Allow all traffic
resource "aws_vpc_security_group_egress_rule" "public_ec2_all_outbound" {
  security_group_id = aws_security_group.public_ec2_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

# 2 - private ec2 instances -- only allow http from load balancer & ssh from public ec2 instances

resource "aws_security_group" "private_ec2_sg" {
  name        = "private-ec2-sg"
  description = "Allow HTTP from ALB and SSH from public EC2"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "private-ec2-sg"
  }
}

# Inbound: HTTP from Load Balancer
resource "aws_vpc_security_group_ingress_rule" "private_ec2_http" {
  security_group_id = aws_security_group.private_ec2_sg.id

  description                  = "HTTP from Load Balancer"
  referenced_security_group_id = aws_security_group.alb_sg.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

# Inbound: SSH from Public EC2
resource "aws_vpc_security_group_ingress_rule" "private_ec2_ssh" {
  security_group_id = aws_security_group.private_ec2_sg.id

  description                  = "SSH from Public EC2"
  referenced_security_group_id = aws_security_group.public_ec2_sg.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
}

# Outbound: Allow all traffic
resource "aws_vpc_security_group_egress_rule" "private_ec2_all_outbound" {
  security_group_id = aws_security_group.private_ec2_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

# 3 - RDS instances -- only allow mysql from private ec2 instances

resource "aws_security_group" "rds_sg" {
  name        = "rds-sg"
  description = "Allow MySQL from private EC2 instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "rds-sg"
  }
}

# Inbound: MySQL from Private EC2
resource "aws_vpc_security_group_ingress_rule" "rds_mysql" {
  security_group_id = aws_security_group.rds_sg.id

  description                  = "MySQL from Private EC2"
  referenced_security_group_id = aws_security_group.private_ec2_sg.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

# Outbound: Allow all traffic
resource "aws_vpc_security_group_egress_rule" "rds_all_outbound" {
  security_group_id = aws_security_group.rds_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

# creating security group for load balancer : -------------------------------------#

resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "Allow HTTP and HTTPS from internet"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "alb-sg"
  }
}

# Inbound: HTTP from Internet
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
}

# Inbound: HTTPS from Internet
resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
}

# Outbound: HTTP to Private EC2
resource "aws_vpc_security_group_egress_rule" "alb_to_private_ec2" {
  security_group_id = aws_security_group.alb_sg.id

  referenced_security_group_id = aws_security_group.private_ec2_sg.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}


# ---------------------------------------------------------------------#

# creating ec2 instances : -----------------------------------------#
resource "aws_instance" "puplic_ec2_ssh_1" {
  ami           = "ami-077b05da33b42e8ba"
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.public_subnet_1.id
  associate_public_ip_address = true
  vpc_security_group_ids = [
  aws_security_group.public_ec2_sg.id
]
  tags = {
    Name = "public-ec2-ssh-1"
  }
  
}

resource "aws_instance" "puplic_ec2_ssh_2" {
  ami           = "ami-077b05da33b42e8ba"
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.public_subnet_2.id
  associate_public_ip_address = true
  vpc_security_group_ids = [
  aws_security_group.public_ec2_sg.id
]
  tags = {
    Name = "public-ec2-ssh-2"
  }
  
}

resource "aws_instance" "private_ec2_web_1" {
  ami           = "ami-077b05da33b42e8ba"
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.private_subnet_9.id
  vpc_security_group_ids = [ aws_security_group.private_ec2_sg.id ]
  tags = {
    Name = "private-ec2-web-1"
  }
  
}

resource "aws_instance" "private_ec2_web_2" {
  ami           = "ami-077b05da33b42e8ba"
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.private_subnet_1.id
  vpc_security_group_ids = [ aws_security_group.private_ec2_sg.id ]
  tags = {
    Name = "private-ec2-web-2"
  }
  
}
# -----------------------------------------------------------------#


# creating load balancer : -------------------------------------#

resource "aws_lb" "main_alb" {
  name               = "main-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb_sg.id
  ]

  subnets = [
    aws_subnet.private_subnet_1.id,
    aws_subnet.private_subnet_2.id
  ]

  tags = {
    Name = "main-alb"
  }
}

# ---------------------------------------------------------------# 

# creating target group : -------------------------------------#

resource "aws_lb_target_group" "web_tg" {
  name     = "web-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    port                = "traffic-port"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    interval            = 30
    timeout             = 5
  }

  tags = {
    Name = "web-target-group"
  }
}


resource "aws_lb_target_group_attachment" "web_1" {
  target_group_arn = aws_lb_target_group.web_tg.arn
  target_id        = aws_instance.private_ec2_web_1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "web_2" {
  target_group_arn = aws_lb_target_group.web_tg.arn
  target_id        = aws_instance.private_ec2_web_2.id
  port             = 80
}


resource "aws_lb_listener" "web_listener" {
  load_balancer_arn = aws_lb.main_alb.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web_tg.arn
  }
}

# Output ALB DNS
output "alb_dns_name" {
  value = aws_lb.main_alb.dns_name
}
# ---------------------------------------------------------------#

# Creating Database ---------------------------------------------# 

resource "aws_db_subnet_group" "db" {
  name       = "db-subnet-group"
  subnet_ids = [aws_subnet.private_subnet_3.id, aws_subnet.private_subnet_9.id] # الـ DB subnets بتاعتك
}

resource "aws_db_instance" "main" {
  identifier             = "main-db"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "appdb"
  username               = "admin"
  manage_master_user_password = true   # AWS يخزن الباسورد في Secrets Manager
  db_subnet_group_name   = aws_db_subnet_group.db.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  multi_az               = true        # بدل git ما تعمل 2 RDS منفصلين
  publicly_accessible    = false
  skip_final_snapshot    = true
}

## the new commit - trash commit
