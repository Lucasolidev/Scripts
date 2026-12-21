# 🚀 Linux & Windows Automation Scripts

![Shell Script](https://img.shields.io/badge/Shell_Script-121011?style=flat&logo=gnu-bash&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-0078D4?style=flat&logo=powershell&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?style=flat&logo=ubuntu&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?style=flat&logo=nginx&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-D22128?style=flat&logo=apache&logoColor=white)
![Zabbix](https://img.shields.io/badge/Zabbix-F11033?style=flat&logo=zabbix&logoColor=white)

Repositório centralizado de scripts de automação, ferramentas de pós-instalação e guias de referência rápida para administração de servidores e estações Linux e Windows.

---

## 📖 Guias de Consulta Rápida (Cheat Sheets)

Acesse os manuais e guias rápidos de consulta para servidores, ferramentas e utilitários:

* 🐧 **[Guia de Ajuda Linux](Ajuda/ajuda_linux.md)** — Atalhos, manipulação de arquivos, permissões, POSIX ACLs, rsync/scp, usuários e comandos essenciais do Ubuntu Server.
* ⚙️ **[Guia de Pós-Instalação & Utilitários Ubuntu](Ajuda/ajuda_pos_install_server_ubuntu.md)** — Manual de uso de todos os utilitários instalados (`btop`, `iotop-c`, `sysstat`, `mtr`, `iperf3`, `nmap`, `jq`, `ufw`, `fail2ban`, `tmux`, etc.) e configurações do servidor Ubuntu 24.04/26.04.
* ⚙️ **[Guia de Pós-Instalação & Utilitários Debian](Ajuda/ajuda_pos_install_server_debian.md)** — Manual de pós-instalação, hardening, particularidades do Debian (`sudo`, `systemd-timesyncd`, repositórios `main`), firewall e utilitários para Debian Server 12 (Bookworm) e 13 (Trixie).
* 🐳 **[Guia de Ajuda Docker & Compose](Ajuda/ajuda_docker.md)** — Comandos de contêineres, imagens, volumes, redes e orquestração com Docker Compose.
* 📊 **[Guia de Ajuda Zabbix](Ajuda/ajuda_zabbix.md)** — Monitoramento, `zabbix_get`, `zabbix_sender`, `zabbix_proxy`, agente 2 e `UserParameter`.
* 🛢️ **[Guia de Ajuda MariaDB & MySQL](Ajuda/ajuda_mariadb_mysql.md)** — Administração SQL, permissões, migração pela rede com `scp`/`rsync`/SSH pipeline, integridade com `mariadb-dump`, restore e otimização.
* 🐘 **[Guia de Ajuda PostgreSQL](Ajuda/ajuda_postgresql.md)** — Administração de roles/bancos, resolução de `pg_hba.conf`, backup com `pg_dump`/`pg_dumpall`, restauração multithread com `pg_restore`, migração via rede e queries de diagnóstico.
* 🏛️ **[Guia de Ajuda Oracle Database & IBM DB2](Ajuda/ajuda_oracle_db2.md)** — Operação corporativa, controle de instâncias e listeners, criação de usuários, export/import com `expdp`/`impdp`, `db2start`/`db2stop`, `db2 backup`/`restore` e migração com `db2move`.
* 🌐 **[Guia de Ajuda DNS BIND9 & DHCP](Ajuda/ajuda_dns_bind9_dhcp.md)** — Servidor de nomes BIND9 (zonas diretas e reversas, `named-checkconf`, `named-checkzone`), ISC-DHCP-Server (escopos, faixas, reservas por MAC e diagnóstico).
* 🔐 **[Guia de Ajuda FreeRADIUS](Ajuda/ajuda_freeradius.md)** — Autenticação RADIUS, clientes NAS em `clients.conf`, usuários locais, diagnóstico avançado com `freeradius -X` e testes com `radtest`.
* 🛡️ **[Guia de Ajuda Firewall UFW & IPTables](Ajuda/ajuda_ufw_iptables.md)** — Regras de firewall, liberação por IP/porta, redirecionamento NAT (Port Forwarding) e `ss`/`tcpdump`.
* 🔒 **[Guia de Ajuda Fail2Ban](Ajuda/ajuda_fail2ban.md)** — Prevenção de intrusão e brute force, status de jails, unban/ban de IPs, whitelists (`ignoreip`) e logs.
* 🌿 **[Guia de Ajuda Git & GitHub](Ajuda/ajuda_git.md)** — Workflow diário, gerenciamento de branches, `stash`, desfazer commits, `reset --hard` e remotos.
* 🐘 **[Guia de Ajuda Samba](Ajuda/ajuda_samba.md)** — Servidor Standalone, Active Directory AD DC, integração de domínio, particularidades de permissões Linux vs Samba, máscaras de herança, `samba-tool` e `smbstatus`.
* 🗂️ **[Guia de Ajuda LDAP / OpenLDAP](Ajuda/ajuda_ldap.md)** — Matriz de parâmetros da CLI (`-x`, `-D`, `-W`, `-H`, `-b`), consultas rápidas com `ldapsearch`, inserção/modificação inline via HereDoc, troca e reset de senha e backup com `slapcat`/`slapadd`.
* 🚀 **[Guia de Ajuda Nginx + PHP-FPM](Ajuda/ajuda_nginx.md)** — Estrutura de diretórios, blocos `server`, Reverse Proxy, PHP-FPM, timeouts e solução de erros (413, 502, 504).
* 🌐 **[Guia de Ajuda Apache2](Ajuda/ajuda_apache2.md)** — Estrutura de diretórios, `a2enmod`, `a2ensite`, suporte a `.htaccess`, POSIX ACLs, VirtualHosts e diagnóstico.
* 🏮 **[Guia de Ajuda Pilha LAMP](Ajuda/ajuda_install_lamp_ubuntu.md)** — Manual de operação do servidor LAMP (Apache 2.4, MariaDB 11.4 LTS, PHP-FPM, POSIX ACLs e diagnóstico).
* ⚡ **[Guia de Ajuda Pilha LEMP](Ajuda/ajuda_install_lemp_ubuntu.md)** — Manual de operação do servidor LEMP (Nginx, MariaDB, PHP-FPM, WebSockets e headers de segurança).
* 🇯 **[Guia de Ajuda Joomla 5 LAMP](Ajuda/ajuda_install_lamp_ubuntu_joomla5.md)** — Manual completo do ambiente Joomla 5 (Apache HTTP/2, FastCGI, OPcache/APCu/Redis, Cron CLI e POSIX ACLs).
* 🖥️ **[Guia de Ajuda Tmux](Ajuda/ajuda_tmux.md)** — Gerenciamento de sessões, navegação de abas, divisão de painéis e rolagem de histórico no terminal.
* 💻 **[Guia de Ajuda WSL 2](Ajuda/ajuda_wsl.md)** — Instalação, gerenciamento de distros, backups (`.tar`), limites do `.wslconfig` e integração Windows/Linux.
* 🪟 **[Guia de Ajuda Windows](Ajuda/ajuda_windows.md)** — Comandos essenciais de PowerShell, CMD, redes e administração de sistemas Windows.
* 📝 **[Guia de Ajuda Vim](Ajuda/ajuda_vim.md)** — Comandos de edição, navegação, buscas e atalhos de teclado no editor Vim.
* 📋 **[Checklist de Coleta Pré-Migração Web](Ajuda/checklist_pre_migracao_joomla.md)** — Procedimento de auditoria, coleta de credenciais, dump de banco, arquivos e DNS antes da virada de servidor.

---

## 🛠️ Principais Scripts de Instalação e Automação

### 1. Pós-Instalação do Ubuntu Server (`pos_install_server_ubuntu.sh`)
A versão **2.5** prepara Ubuntu Server 24.04/26.04 com utilitários, locales, teclado, horário, SSH validado, Fail2Ban, Auditd e UFW. Preserva a liberação Zabbix `10050/tcp`, detecta portas SSH e aplica administração ampla somente ao grupo operacional informado, preservando maiúsculas/minúsculas, com barreiras operacionais contra alterações diretas de contas e SSH — sem prometer isolamento contra outro administrador. Inclui backups de configurações, relatório em falhas e Vim opcional com perfis existentes preservados.

Consulte as opções, códigos de saída e o [roteiro de homologação em VM limpa](Ajuda/ajuda_pos_install_server_ubuntu.md#-11-roteiro-de-homologação-na-vm-limpa). Alterações locais precisam ser transferidas à VM; o comando abaixo baixa somente a versão já publicada em `main`.

```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/pos_install_server_ubuntu.sh -O pos_install_server_ubuntu.sh && chmod +x pos_install_server_ubuntu.sh && sudo ./pos_install_server_ubuntu.sh
```

### 2. Pós-Instalação do Debian Server (`pos_install_server_debian.sh`)
A versão **2.5** prepara o **Debian Server 12 (Bookworm) e 13 (Trixie)** com a mesma robustez, padrão visual, segurança atômica e auditoria. Trata particularidades do Debian como a garantia da instalação do `sudo` (caso não venha na imagem mínima), cliente NTP via `systemd-timesyncd`, repositórios oficiais `main`, pacotes `7zip` e `bind9-dnsutils`, hardening SSH centralizado, Fail2Ban com backend systemd, Auditd com monitoramento do `/etc/network`, UFW dual-stack, Vim Sonokai opcional e banner dinâmico no login:

```bash
wget https://raw.githubusercontent.com/Lucasolidev/Scripts/main/pos_install_server_debian.sh -O pos_install_server_debian.sh && sudo chmod +x pos_install_server_debian.sh && sudo ./pos_install_server_debian.sh
```

### 3. Pós-Instalação do Ubuntu Desktop (`pos_install_desktop.sh`)
Prepara uma nova estação Ubuntu Desktop com o gerenciador `nala`, ferramentas dev/diagnóstico (`btop`, `build-essential`, `jq`, `tldr`, `htop`), Flatpak/Flathub, Google Chrome, Hack Nerd Font, Vim configurado, Zsh com Oh My Zsh (tema Agnoster), teclado dual (ABNT2 + US-Intl) e Firewall UFW ativado:
```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/pos_install_desktop.sh -O pos_install_desktop.sh && chmod +x pos_install_desktop.sh && sudo ./pos_install_desktop.sh
```

### 3. Instalador LEMP - Nginx + MariaDB + PHP-FPM (`install_lemp_ubuntu.sh`)
Instala e otimiza a pilha LEMP com suporte a PHP-FPM (uploads ilimitados, timeouts de 7200s, `server_tokens off`, `disable_functions` ativas), MariaDB Server seguro, suporte a WebSockets, herança de permissões automática com POSIX ACLs e firewall Fail2Ban (com jaula `nginx-botsearch`) e UFW:
```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/install_lemp_ubuntu.sh -O install_lemp_ubuntu.sh && chmod +x install_lemp_ubuntu.sh && sudo ./install_lemp_ubuntu.sh
```

### 4. Instalador LAMP - Apache2 + MariaDB + PHP (`install_lamp_ubuntu.sh`)
Instala e otimiza a pilha LAMP (Apache2 com mod_rewrite, `ServerTokens Prod`, MariaDB Server seguro, PHP com `disable_functions` de risco inativas, suporte a phpMyAdmin opcional, POSIX ACLs e Fail2Ban com `apache-badbots`):
```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/install_lamp_ubuntu.sh -O install_lamp_ubuntu.sh && chmod +x install_lamp_ubuntu.sh && sudo ./install_lamp_ubuntu.sh
```

### 5. Instalador LAMP Especializado - Joomla 5.x (`install_lamp_ubuntu_joomla5.sh`)
Instala e configura a pilha LAMP genérica e reutilizável para qualquer domínio com todos os **requisitos recomendados oficiais do Joomla 5.x** (Apache 2.4 com mod_rewrite/HTTP2, MariaDB 11.4 com UTF8MB4, PHP 8.3 com memória de 512MB, OPcache otimizado, rotinas agendadas no Cron para `cli/joomla.php`, headers de segurança e permissões POSIX ACL):
```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/install_lamp_ubuntu_joomla5.sh -O install_lamp_ubuntu_joomla5.sh && chmod +x install_lamp_ubuntu_joomla5.sh && sudo ./install_lamp_ubuntu_joomla5.sh
```

### 6. Auditoria e Inventário do Servidor Linux (`auditoria_servidor_inventario.sh`)
Script não-invasivo de diagnóstico e varredura completa pré-migração. Mapeia versão do SO, hardware, **todas as portas em escuta e seus processos/aplicações**, servidores web (Apache/Nginx) e VirtualHosts, versões do PHP/módulos, bancos de dados (MariaDB/MySQL/Postgres), **detecção automática de CMSs no disco (Joomla, WordPress, Laravel)**, regras de firewall, crontabs e contêineres Docker. Gera relatório estruturado salvo automaticamente na pasta **Home do usuário** e em `/root`:
```bash
wget https://raw.githubusercontent.com/lucasolidev/scripts/main/auditoria_servidor_inventario.sh -O auditoria_servidor_inventario.sh && chmod +x auditoria_servidor_inventario.sh && sudo ./auditoria_servidor_inventario.sh
```

### 7. Instalador Schneider APC PowerChute Serial Shutdown (`install_apc_powerchute.sh`)
Instala e configura o agente de gerenciamento para nobreaks APC (**PowerChute Serial Shutdown v1.6.0-301**) em servidores **Ubuntu Server (24.04 / 26.04 LTS)** com suporte a comunicação USB e Serial. Prepara o runtime Java OpenJDK 17 headless, cria o usuário de serviço dedicado `pcssagent`, configura o serviço systemd com inicialização automática e ajusta regras no firewall UFW para as portas web segura (HTTPS 6547) e SNMP:
```bash
wget https://raw.githubusercontent.com/Lucasolidev/Scripts/main/install_apc_powerchute.sh -O install_apc_powerchute.sh && chmod +x install_apc_powerchute.sh && sudo ./install_apc_powerchute.sh
```



### 8. Instalador e Atualizador do Banner Dinâmico (`install_motd_banner.sh`)
Instala ou atualiza de forma autônoma (sem alterar pacotes APT) apenas o **Banner Dinâmico de Boas-Vindas** (`/usr/local/bin/motd_banner.sh`, `/etc/profile.d/motd_banner.sh`, `/etc/bash.bashrc` e comando rápido `motd`) em servidores **Ubuntu** e **Debian** (VMs, servidores físicos, contêineres LXC e WSL). Exibe Hostname, Sistema, Kernel, Data de instalação ou primeiro boot, Uptime, CPU/Load, barras de RAM/SWAP/Discos, IP/Máscara, Gateway, DNS, Status do Firewall UFW e Reboot Pendente:
```bash
wget https://raw.githubusercontent.com/Lucasolidev/Scripts/main/install_motd_banner.sh -O install_motd_banner.sh && sudo chmod +x install_motd_banner.sh && sudo ./install_motd_banner.sh
```

---

## 📐 Padrões de Código e Templates
* 📄 **[Template Padrão Shell Script](Architecture/Arquitetura_Shell_Scripts.md)** — Modelo padrão com paleta de cores ANSI, logs, hardening e cabeçalhos visuais para scripts Bash.
* 📄 **[Template Padrão PowerShell Script](Architecture/Arquitetura_PowerShell_Scripts.md)** — Modelo padrão para scripts de automação em PowerShell.
* 📐 **[Padrão de Guias de Ajuda](Architecture/Arquitetura_Ajuda.md)** — Especificação e padronização para a criação de novos manuais e cheat sheets.
