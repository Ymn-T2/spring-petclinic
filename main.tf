
provider "aws" {
  region = "us-east-1"
}

# Find the existing security group
data "aws_security_group" "mysg" {
  filter {
    name   = "group-name"
    values = ["mysg"]
  }
}

# Tomcat Server
resource "aws_instance" "tomcat_server" {
  ami                    = "ami-084568db4383264d4"
  instance_type          = "t2.micro"
  key_name               = "mujahed"

  vpc_security_group_ids = [
    data.aws_security_group.mysg.id
  ]

  tags = {
    Name = "tomcat-server"
  }
}

# MySQL Server
resource "aws_instance" "mysql_server" {
  ami                    = "ami-084568db4383264d4"
  instance_type          = "t2.micro"
  key_name               = "mujahed"

  vpc_security_group_ids = [
    data.aws_security_group.mysg.id
  ]

  tags = {
    Name = "mysql-server"
  }
}

# Maven Server
resource "aws_instance" "maven_server" {
  ami                    = "ami-084568db4383264d4"
  instance_type          = "t2.micro"
  key_name               = "mujahed"

  vpc_security_group_ids = [
    data.aws_security_group.mysg.id
  ]

  tags = {
    Name = "maven-server"
  }
}

# Outputs
output "tomcat_server_ip" {
  value = aws_instance.tomcat_server.public_ip
}

output "mysql_server_ip" {
  value = aws_instance.mysql_server.public_ip
}

output "maven_server_ip" {
  value = aws_instance.maven_server.public_ip
}
