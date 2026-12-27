LINUX_SSH_ARGS ?= --ask-pass

.PHONY: check-linux-endpoint check-windows-endpoint check-wazuh-server

check-linux-endpoint:
	.venv/bin/ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/verify-linux-bootstrap.yml --limit soc-linux $(LINUX_SSH_ARGS)

check-windows-endpoint:
	.venv/bin/ansible -i ansible/inventory/hosts.yml soc-windows -m ansible.windows.win_ping --ask-pass

check-wazuh-server:
	.venv/bin/ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/verify-linux-bootstrap.yml --limit soc-wazuh $(LINUX_SSH_ARGS)
