#!/bin/bash
# ------------------------------------------------
# Version: 1.2
# ------------------------------------------------
VERSION="1.2"
# ==============================================================================
# SCRIPT DE INSTALAÇÃO E CONFIGURAÇÃO DO ZABBIX PROXY 7.4 - UBUNTU 24.04 / 26.04
# COM SUPORTE A SQLITE3, AGENTE ZABBIX, SNMP E CRIPTOGRAFIA PSK
# ==============================================================================
# Execução recomendada (copiar e colar comando único):
# wget https://raw.githubusercontent.com/Lucasolidev/Scripts/main/install_zabbix7.4_proxy.sh -O install_zabbix7.4_proxy.sh && sudo chmod +x install_zabbix7.4_proxy.sh && sudo ./install_zabbix7.4_proxy.sh
# ==============================================================================

set -Eeuo pipefail
umask 077
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a
export UCF_FORCE_CONFFOLD=1
export LC_ALL=C.UTF-8
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# ==============================================================================
# 1 - INICIALIZAÇÃO, VALIDAÇÕES E FUNÇÕES BASE
# ==============================================================================

# 1.1 - PALETA DE CORES, ESTILOS (ANSI) E FUNÇÕES VISUAIS
readonly NC=$'\033[0m'
readonly BOLD=$'\033[1m'
readonly DIM=$'\033[2m'

readonly FG_BLUE=$'\033[94m'
readonly FG_CYAN=$'\033[36m'
readonly FG_YELLOW=$'\033[33m'
readonly FG_GREEN=$'\033[32m'
readonly FG_RED=$'\033[31m'
readonly FG_WHITE=$'\033[37m'

readonly ARROW="❯"

draw_separator() {
    printf '%b\n' "${DIM}${FG_CYAN}────────────────────────────────────────────────────────────────${NC}"
}

print_header() {
    local title="$1"
    printf '\n%b\n' "${FG_BLUE}${BOLD}${ARROW} ${title}${NC}"
    draw_separator
}

get_service_status() {
    local service="$1"
    if systemctl is-active --quiet "$service" 2>/dev/null; then
        printf 'Ativo'
    else
        printf 'Inativo'
    fi
}

log_info()    { printf '%b %s\n' "  ${FG_CYAN}[i]${NC}  ${BOLD}INFO:${NC}     " "$1"; }
log_success() { printf '%b %s\n' "  ${FG_GREEN}[+]${NC}  ${FG_GREEN}${BOLD}SUCESSO:${NC}  " "$1"; }
log_warning() { printf '%b %s\n' "  ${FG_YELLOW}[!]${NC}  ${FG_YELLOW}${BOLD}ATENÇÃO:${NC}  " "$1"; }
log_error()   { printf '%b %s\n' "  ${FG_RED}[x]${NC}  ${FG_RED}${BOLD}ERRO:${NC}     " "$1" >&2; }
log_skipped() { printf '%b %s\n' "  ${FG_RED}[-]${NC}  ${FG_RED}${BOLD}PULADO:${NC}   " "$1"; }

print_alert_box() {
    local msg="$1"
    printf '\n  %b %b%s%b\n\n' "${FG_YELLOW}${BOLD}⚠ ATENÇÃO REQUERIDA:${NC}" "${FG_YELLOW}" "$msg" "${NC}"
}

print_tree_row() {
    local branch="$1" label="$2" val="$3" color="${4:-$FG_CYAN}" badge="${5:-}"
    local pad=$((23 - ${#label}))
    if (( pad < 1 )); then pad=1; fi
    if [[ -n "$badge" ]]; then
        printf '     %b%s%b %b%s%*s%b%b %b%s%b\n' "${DIM}${FG_CYAN}" "$branch" "$NC" "$BOLD" "$label" "$pad" '' "$NC" "$badge" "$color" "$val" "$NC"
    else
        printf '     %b%s%b %b%s%*s%b%b%s%b\n' "${DIM}${FG_CYAN}" "$branch" "$NC" "$BOLD" "$label" "$pad" '' "$NC" "$color" "$val" "$NC"
    fi
}

fatal() {
    log_error "$1"
    exit 1
}

PENDENCIAS=()
PACOTES_INSTALADOS=()
ETAPA="inicialização"

pendencia() {
    PENDENCIAS+=("$1")
    log_warning "$1"
}

# Invocada indiretamente pelo trap ERR.
# shellcheck disable=SC2317,SC2329
erro_execucao() {
    log_error "Falha na etapa '${ETAPA:-inicialização}', linha $1 (código $2). Consulte o relatório para detalhes."
}

# 1.2 - ESCRITA ATÔMICA, BACKUPS E FINALIZAÇÃO DE LOGS
backup_file() {
    local path="$1"
    [[ ! -L "$path" ]] || { log_error "Destino administrativo é um link simbólico: $path"; return 1; }
    if [[ -e "$path" && ! -e "${BACKUP_DIR}${path}" ]]; then
        [[ -f "$path" ]] || { log_error "Destino não é arquivo regular: $path"; return 1; }
        mkdir -p -- "${BACKUP_DIR}$(dirname "$path")" || return 1
        cp -a -- "$path" "${BACKUP_DIR}${path}" || return 1
    fi
}

install_config() {
    local src="$1" dest="$2" mode="${3:-644}" owner="${4:-root}" group="${5:-root}" tmp
    backup_file "$dest" || return 1
    tmp=$(mktemp "$(dirname "$dest")/.zabbix-proxy-cfg.XXXXXXXX") || return 1
    if ! install -o "$owner" -g "$group" -m "$mode" -- "$src" "$tmp" || ! mv -fT -- "$tmp" "$dest"; then
        rm -f -- "$tmp"
        return 1
    fi
}

# Abre a origem como root e transmite pelo stdin. Toda escrita na home ocorre
# depois de abandonar root, inclusive mktemp/rename. Não há chown como root.
# shellcheck disable=SC2317,SC2329,SC2016
copy_to_home() {
    local user="$1" home_dir="$2" src="$3" name="$4"
    [[ "$home_dir" == /* && "$home_dir" != / && "$name" != */* ]] || return 1
    runuser -u "$user" -- env -u BASH_ENV bash --noprofile --norc -c '
        set -eu
        umask 077
        cd -- "$1"
        tmp=$(mktemp .zabbix-proxy-log.XXXXXXXX)
        trap '\''rm -f -- "$tmp"'\'' EXIT
        cat > "$tmp"
        mv -fT -- "$tmp" "$2"
    ' bash "$home_dir" "$name" < "$src"
}

# Finalizador único: fecha tee antes de copiar e preserva falhas/sinais.
# shellcheck disable=SC2317,SC2329
finalizar() {
    local rc="$1" home_dir root_saved=0 backup_msg tmp_log old_f
    local -a old_logs=()
    trap - EXIT ERR INT TERM HUP
    set +e

    if (( rc == 0 && ${#PENDENCIAS[@]} > 0 )); then
        rc=3
    fi

    backup_msg="${BACKUP_DIR:-N/A}"
    if [[ -d "${BACKUP_DIR:-}" ]] && rmdir -- "$BACKUP_DIR" 2>/dev/null; then
        backup_msg="Nenhum arquivo alterado exigiu backup (diretório vazio removido)"
    fi

    printf '\n  %sResultado: código %s. Finalizado em: %s%s\n' "$DIM" "$rc" "$(date '+%d/%m/%Y %H:%M:%S')" "$NC"
    printf '  %sRelatório previsto: /root/%s | Backups: %s%s\n\n' "$DIM" "$LOG_FILENAME" "$backup_msg" "$NC"

    if [[ -n "${TEE_PID:-}" ]]; then
        exec 1>&3 2>&4
        wait "$TEE_PID" || { log_error "Falha na captura do relatório."; (( rc != 0 )) || rc=1; }
    fi

    if [[ -f "${LOG_TMP:-}" ]]; then
        tmp_log=$(mktemp /root/.relatorio_zabbix74_proxy.XXXXXXXX 2>/dev/null) || tmp_log=""
        if [[ -n "$tmp_log" ]] && install -o root -g root -m 600 -- "$LOG_TMP" "$tmp_log" && mv -fT -- "$tmp_log" "/root/${LOG_FILENAME}"; then
            root_saved=1
            log_success "Relatório salvo: /root/${LOG_FILENAME}"
            tmp_log=$(mktemp /root/.relatorio_zabbix74_proxy.XXXXXXXX 2>/dev/null) || tmp_log=""
            if [[ -z "$tmp_log" ]] || ! install -o root -g root -m 600 -- "$LOG_TMP" "$tmp_log" || ! mv -fT -- "$tmp_log" "/root/${LOG_LATEST}"; then
                rm -f -- "$tmp_log"
                log_warning "Não foi possível atualizar o atalho /root/${LOG_LATEST}."
                (( rc != 0 )) || rc=3
            else
                log_success "Atalho do último log: /root/${LOG_LATEST}"
            fi
            mapfile -t old_logs < <(find /root -maxdepth 1 -type f -name 'relatorio_install_zabbix7.4_proxy_[0-9]*.log' -printf '%T@ %p\n' 2>/dev/null | sort -rn | awk 'NR>10 {sub(/^[^ ]+ /,""); print}')
            for old_f in "${old_logs[@]}"; do rm -f -- "$old_f"; done
        else
            rm -f -- "$tmp_log"
            log_error "Não foi possível salvar em /root; relatório preservado em ${LOG_TMP}"
            (( rc != 0 )) || rc=1
        fi

        if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]] && id "$SUDO_USER" >/dev/null 2>&1; then
            home_dir=$(getent passwd "$SUDO_USER" | cut -d: -f6)
            if [[ -d "$home_dir" ]]; then
                if copy_to_home "$SUDO_USER" "$home_dir" "$LOG_TMP" "$LOG_FILENAME" &&
                   copy_to_home "$SUDO_USER" "$home_dir" "$LOG_TMP" "$LOG_LATEST"; then
                    log_success "Cópia do relatório salva na home de ${SUDO_USER}: ${home_dir}/${LOG_FILENAME}"
                else
                    log_warning "Cópia para a home de ${SUDO_USER} falhou; consulte o relatório em /root."
                    (( rc != 0 )) || rc=3
                fi
            fi
        fi
    fi

    if (( root_saved )); then
        rm -rf -- "$RUNTIME_DIR"
    fi
    exit "$rc"
}

# 1.3 - VALIDAÇÃO DE PRIVILÉGIOS, SO SUPORTADO E INICIALIZAÇÃO DE LOGS
if [[ "$(id -u)" -ne 0 ]]; then
    fatal "Este script precisa ser executado como root (use sudo)."
fi

[[ -r /etc/os-release ]] || fatal "Arquivo /etc/os-release indisponível; não foi possível identificar o sistema."
OS_ID=$(sed -n 's/^ID=//p' /etc/os-release | tr -d '"'\''')
OS_VERSION=$(sed -n 's/^VERSION_ID=//p' /etc/os-release | tr -d '"'\''')
OS_CODENAME=$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release | tr -d '"'\''')

[[ "${OS_ID:-}" == "ubuntu" ]] || fatal "Distribuição não suportada: '${OS_ID:-desconhecida}'. Este script é exclusivo para Ubuntu Server."

case "${OS_VERSION:-}" in
    24.04)
        OS_LABEL="Ubuntu Server 24.04 LTS (${OS_CODENAME:-noble})"
        ;;
    26.04)
        OS_LABEL="Ubuntu Server 26.04 LTS (${OS_CODENAME:-resolute})"
        ;;
    *)
        fatal "Versão do Ubuntu não suportada: '${OS_VERSION:-desconhecida}' (${OS_CODENAME:-?}). Versões homologadas: 24.04 LTS e 26.04 LTS."
        ;;
esac

[[ -d /run/systemd/system ]] || fatal "É necessário systemd em execução."

for cmd in apt-get dpkg systemctl flock runuser getent mktemp install tee awk sed openssl; do
    command -v "$cmd" >/dev/null 2>&1 || fatal "Pré-requisito do sistema ausente: $cmd"
done

exec 9>/run/lock/install-zabbix74-proxy.lock
flock -n 9 || fatal "Outra execução deste script já está em andamento."

LOG_TIMESTAMP=$(date '+%d%m%Y_%H%M')
LOG_FILENAME="relatorio_install_zabbix7.4_proxy_${LOG_TIMESTAMP}.log"
if [[ -e "/root/${LOG_FILENAME}" || -L "/root/${LOG_FILENAME}" ]]; then
    LOG_FILENAME="relatorio_install_zabbix7.4_proxy_${LOG_TIMESTAMP}_$$.log"
fi
LOG_LATEST="relatorio_install_zabbix7.4_proxy_latest.log"

RUNTIME_DIR=$(mktemp -d -p /tmp install_zabbix74_proxy.XXXXXXXX) || exit 1
chmod 700 "$RUNTIME_DIR"
BACKUP_DIR=$(mktemp -d "/root/backup_install_zabbix7.4_proxy_${LOG_TIMESTAMP}.XXXXXXXX") || exit 1
chmod 700 "$BACKUP_DIR"
LOG_TMP="${RUNTIME_DIR}/${LOG_FILENAME}"
touch "$LOG_TMP" && chmod 600 "$LOG_TMP"

exec 3>&1 4>&2
exec > >(tee -a "$LOG_TMP") 2>&1
TEE_PID=$!

trap 'erro_execucao "$LINENO" "$?"' ERR
trap 'finalizar "$?"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# ==============================================================================
# 2 - COLETA DE PARÂMETROS E VALIDAÇÃO DE ENTRADAS
# ==============================================================================
ETAPA="coleta de parâmetros"
print_header "COLETA DE PARÂMETROS"

log_info "Sistema detectado: ${FG_GREEN}${OS_LABEL}${NC}"

is_valid_zbx_name() {
    [[ "$1" =~ ^[a-zA-Z0-9._-]{1,128}$ ]]
}

is_valid_host_or_ip() {
    local val="$1"
    [[ "$val" =~ ^[a-zA-Z0-9.:_-]{1,253}$ ]] && [[ "$val" != -* ]]
}

is_valid_ip() {
    local ip="$1" o1 o2 o3 o4
    if [[ "$ip" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]]; then
        o1=${BASH_REMATCH[1]} o2=${BASH_REMATCH[2]} o3=${BASH_REMATCH[3]} o4=${BASH_REMATCH[4]}
        (( 10#$o1 <= 255 && 10#$o2 <= 255 && 10#$o3 <= 255 && 10#$o4 <= 255 ))
        return $?
    fi
    [[ "$ip" =~ ^[0-9a-fA-F:]+$ && "$ip" == *:* ]]
}

ask_validated() {
    local var_name="$1" prompt_label="$2" default_val="$3" validator="$4" err_msg="$5" value="" valid=1
    while :; do
        read -r -p "  ${FG_YELLOW}${ARROW} ${prompt_label} [${default_val}]: ${NC}" value || exit 2
        value="${value:-$default_val}"
        valid=1
        case "$validator" in
            zbx_name)    is_valid_zbx_name "$value" && valid=0 ;;
            host_or_ip)  is_valid_host_or_ip "$value" && valid=0 ;;
        esac
        if (( valid == 0 )); then
            printf -v "$var_name" '%s' "$value"
            return 0
        fi
        log_warning "$err_msg"
    done
}

detect_local_ip() {
    local ip=""
    if command -v ip >/dev/null 2>&1; then
        ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1; i<=NF; i++) if ($i == "src") {print $(i+1); exit}}')
    fi
    if [[ -z "$ip" ]]; then
        ip=$(hostname -I 2>/dev/null | awk '{for (i=1; i<=NF; i++) if ($i !~ /^127\./ && $i ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) {print $i; exit}}')
    fi
    if [[ -n "$ip" ]] && is_valid_ip "$ip"; then
        printf '%s' "$ip"
    else
        printf '127.0.0.1'
    fi
}

DEFAULT_PROXY_HOSTNAME="Cliente_ZabbixProxy"
ask_validated PROXY_HOSTNAME "Hostname do Proxy" "$DEFAULT_PROXY_HOSTNAME" zbx_name \
    "Hostname inválido. Use apenas letras, números, '.', '_' ou '-' (sem espaços ou caracteres especiais)."
log_info "Hostname do Proxy definido: ${FG_GREEN}${PROXY_HOSTNAME}${NC}"

DEFAULT_AGENT_HOSTNAME="Cliente_ServProg"
ask_validated AGENT_HOSTNAME "Hostname do Agente" "$DEFAULT_AGENT_HOSTNAME" zbx_name \
    "Hostname inválido. Use apenas letras, números, '.', '_' ou '-' (sem espaços ou caracteres especiais)."
log_info "Hostname do Agente definido: ${FG_GREEN}${AGENT_HOSTNAME}${NC}"

DEFAULT_SERVER_HOST="monitor.geset.com.br"
ask_validated ZBX_SERVER_HOST "Servidor Zabbix Server central" "$DEFAULT_SERVER_HOST" host_or_ip \
    "Endereço do servidor inválido. Informe um FQDN ou endereço IP válido."
log_info "Servidor central definido: ${FG_GREEN}${ZBX_SERVER_HOST}${NC}"

PROXY_IP=$(detect_local_ip)
log_info "IP local detectado automaticamente para o Agente: ${FG_GREEN}${PROXY_IP}${NC}"

# ==============================================================================
# 3 - REPOSITÓRIO OFICIAL E INSTALAÇÃO DE PACOTES (ISOLADO POR VERSÃO DO SO)
# ==============================================================================
ETAPA="repositório e pacotes"
print_header "REPOSITÓRIO E INSTALAÇÃO DE PACOTES"

apt_nonint() {
    (
        umask 022
        apt-get \
            -o DPkg::Lock::Timeout=120 \
            -o Dpkg::Options::="--force-confdef" \
            -o Dpkg::Options::="--force-confold" \
            "$@"
    ) > "${RUNTIME_DIR}/apt.log" 2>&1 < /dev/null
}

dpkg_nonint() {
    (
        umask 022
        dpkg --force-confdef --force-confold "$@"
    ) > "${RUNTIME_DIR}/apt.log" 2>&1 < /dev/null
}

show_apt_log_tail() {
    if [[ -s "${RUNTIME_DIR}/apt.log" ]]; then
        log_warning "Últimas linhas da saída do APT/DPKG:"
        tail -n 15 "${RUNTIME_DIR}/apt.log" | sed 's/^/    /'
    fi
}

# Garante curl e ca-certificates antes do download HTTPS do repositório oficial
if ! command -v curl >/dev/null 2>&1 || [[ ! -d /etc/ssl/certs ]]; then
    log_info "Instalando pré-requisitos de download HTTPS (curl e ca-certificates)..."
    if ! apt_nonint update; then
        show_apt_log_tail
        fatal "Falha ao atualizar catálogo APT inicial. Verifique rede e repositórios."
    fi
    for pre_pkg in curl ca-certificates; do
        if apt_nonint install -y "$pre_pkg"; then
            log_success "Pré-requisito '$pre_pkg' disponível."
            PACOTES_INSTALADOS+=("$pre_pkg")
        else
            show_apt_log_tail
            fatal "Falha ao instalar pré-requisito essencial: '$pre_pkg'."
        fi
    done
fi

# Separação rígida por versão do Ubuntu (Item 10 da Arquitetura)
case "$OS_VERSION" in
    24.04)
        REPO_DEB="zabbix-release_latest_7.4+ubuntu24.04_all.deb"
        REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/${REPO_DEB}"
        log_info "Ramo Ubuntu 24.04 LTS (Noble): baixando repositório oficial Zabbix 7.4..."
        curl -fsSL "$REPO_URL" -o "${RUNTIME_DIR}/${REPO_DEB}" || fatal "Falha ao baixar repositório Zabbix 7.4 para Ubuntu 24.04."
        if ! dpkg_nonint -i "${RUNTIME_DIR}/${REPO_DEB}"; then
            show_apt_log_tail
            fatal "Falha ao registrar pacote de repositório Zabbix 7.4 (Ubuntu 24.04)."
        fi
        log_success "Repositório Zabbix 7.4 (Ubuntu 24.04) adicionado."
        ;;
    26.04)
        REPO_DEB="zabbix-release_latest_7.4+ubuntu26.04_all.deb"
        REPO_URL="https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/${REPO_DEB}"
        log_info "Ramo Ubuntu 26.04 LTS (Resolute): baixando repositório oficial Zabbix 7.4..."
        curl -fsSL "$REPO_URL" -o "${RUNTIME_DIR}/${REPO_DEB}" || fatal "Falha ao baixar repositório Zabbix 7.4 para Ubuntu 26.04."
        if ! dpkg_nonint -i "${RUNTIME_DIR}/${REPO_DEB}"; then
            show_apt_log_tail
            fatal "Falha ao registrar pacote de repositório Zabbix 7.4 (Ubuntu 26.04)."
        fi
        log_success "Repositório Zabbix 7.4 (Ubuntu 26.04) adicionado."
        ;;
esac
PACOTES_INSTALADOS+=("zabbix-release")

log_info "Atualizando catálogo de pacotes..."
if ! apt_nonint update; then
    show_apt_log_tail
    fatal "Falha ao atualizar o catálogo de pacotes APT após adicionar o repositório Zabbix."
fi
log_success "Catálogo de pacotes atualizado."

# Garante permissão de travessia em /etc/zabbix e /etc/snmp antes do postinst dos pacotes
install -d -o root -g root -m 0755 /etc/zabbix /etc/snmp
[[ ! -d /etc/zabbix/zabbix_agentd.d ]] || chmod 0755 /etc/zabbix/zabbix_agentd.d
[[ ! -d /etc/zabbix/zabbix_proxy.d ]] || chmod 0755 /etc/zabbix/zabbix_proxy.d

PACOTES_ESSENCIAIS=(
    "zabbix-proxy-sqlite3"
    "zabbix-agent"
    "curl"
    "snmpd"
    "fping"
    "openssl"
    "snmp"
    "sqlite3"
)

PACOTES_OPCIONAIS=(
    "snmp-mibs-downloader"
)

for pkg in "${PACOTES_ESSENCIAIS[@]}"; do
    log_info "Instalando pacote essencial: ${pkg}..."
    if apt_nonint install -y "$pkg"; then
        log_success "Pacote '${pkg}' instalado com sucesso."
        PACOTES_INSTALADOS+=("$pkg")
    else
        show_apt_log_tail
        fatal "Falha na instalação da dependência essencial '${pkg}'. Verifique também /var/log/apt/term.log."
    fi
done

for pkg in "${PACOTES_OPCIONAIS[@]}"; do
    log_info "Instalando utilitário opcional: ${pkg}..."
    if apt_nonint install -y "$pkg"; then
        log_success "Utilitário '${pkg}' instalado com sucesso."
        PACOTES_INSTALADOS+=("$pkg")
    else
        pendencia "Utilitário opcional '${pkg}' indisponível ou não instalado (verifique componente multiverse/rede)."
    fi
done

# ==============================================================================
# 4 - PREPARAÇÃO DE DIRETÓRIOS E BANCO DE DADOS (SQLITE3)
# ==============================================================================
ETAPA="diretórios e banco sqlite3"
print_header "ESTRUTURA DE DIRETÓRIOS E BANCO DE DADOS (SQLITE3)"

if ! getent group zabbix >/dev/null 2>&1 || ! getent passwd zabbix >/dev/null 2>&1; then
    fatal "Usuário ou grupo de sistema 'zabbix' não encontrado após a instalação do pacote."
fi

install -d -o zabbix -g zabbix -m 0775 /var/log/zabbix /var/lib/zabbix /run/zabbix
install -d -o root -g root -m 0755 /etc/zabbix
log_success "Diretórios de trabalho do Zabbix preparados com proprietário zabbix:zabbix."

DB_PATH="/var/lib/zabbix/zabbix.db"
if [[ ! -f "$DB_PATH" ]]; then
    SCHEMA_PATH=""
    for candidate in \
        "/usr/share/doc/zabbix-proxy-sqlite3/schema.sql.gz" \
        "/usr/share/zabbix-sql-scripts/sqlite3/proxy.sql.gz"; do
        if [[ -f "$candidate" ]]; then
            SCHEMA_PATH="$candidate"
            break
        fi
    done

    if [[ -n "$SCHEMA_PATH" ]]; then
        log_info "Populando schema inicial do SQLite3 para o Zabbix Proxy..."
        DB_TMP=$(mktemp /var/lib/zabbix/.zabbix.db.XXXXXXXX) || fatal "Falha ao criar arquivo temporário para o banco SQLite3."
        if zcat "$SCHEMA_PATH" | sqlite3 "$DB_TMP" && chown zabbix:zabbix "$DB_TMP" && chmod 0660 "$DB_TMP" && mv -fT -- "$DB_TMP" "$DB_PATH"; then
            log_success "Banco de dados SQLite3 inicializado em: ${DB_PATH}"
        else
            rm -f -- "$DB_TMP"
            fatal "Falha ao popular o banco de dados SQLite3 em ${DB_PATH}."
        fi
    else
        log_info "Zabbix 7.4 Proxy criará e inicializará automaticamente o banco SQLite3 em '${DB_PATH}' na primeira execução."
    fi
else
    log_skipped "Banco de dados SQLite3 já existente em: ${DB_PATH}"
fi

# ==============================================================================
# 5 - GERAÇÃO DE CHAVE CRIPTOGRÁFICA PSK (SEGURA)
# ==============================================================================
ETAPA="chave psk"
print_header "CHAVE CRIPTOGRÁFICA PSK"

PSK_FILE="/etc/zabbix/zabbix_proxy.psk"
if [[ ! -f "$PSK_FILE" ]]; then
    log_info "Gerando nova chave PSK de 256 bits..."
    PSK_TMP=$(mktemp /etc/zabbix/.zabbix_proxy.psk.XXXXXXXX) || fatal "Falha ao criar arquivo temporário para a chave PSK."
    if openssl rand -hex 32 > "$PSK_TMP" && chown zabbix:zabbix "$PSK_TMP" && chmod 0600 "$PSK_TMP" && mv -fT -- "$PSK_TMP" "$PSK_FILE"; then
        log_success "Chave PSK gerada em ${PSK_FILE} com permissões 0600."
    else
        rm -f -- "$PSK_TMP"
        fatal "Falha ao gerar ou gravar a chave PSK em ${PSK_FILE}."
    fi
else
    chown zabbix:zabbix "$PSK_FILE"
    chmod 0600 "$PSK_FILE"
    log_skipped "Chave PSK já existente em: ${PSK_FILE} (preservada com modo 0600)."
fi

# ==============================================================================
# 6 - ARQUIVOS DE CONFIGURAÇÃO (PROXY, AGENTE E SNMP)
# ==============================================================================
ETAPA="arquivos de configuração"
print_header "CONFIGURAÇÃO DOS SERVIÇOS"

log_info "Preparando /etc/zabbix/zabbix_proxy.conf..."
cat << EOF > "${RUNTIME_DIR}/zabbix_proxy.conf"
Server=${ZBX_SERVER_HOST}
Hostname=${PROXY_HOSTNAME}
DBName=/var/lib/zabbix/zabbix.db
LogFile=/var/log/zabbix/zabbix_proxy.log
PidFile=/run/zabbix/zabbix_proxy.pid
SocketDir=/run/zabbix
FpingLocation=/usr/bin/fping
ProxyMode=0
LogFileSize=10
DebugLevel=3
CacheSize=2G
DataSenderFrequency=30
ProxyOfflineBuffer=24
ProxyLocalBuffer=4
UnavailableDelay=20
UnreachablePeriod=60
ProxyConfigFrequency=60
HistoryCacheSize=32M
StartIPMIPollers=1
Timeout=5
StartPingers=5
StartDiscoverers=5
StartVMwareCollectors=5
TLSConnect=psk
TLSAccept=psk
TLSPSKIdentity=${PROXY_HOSTNAME}
TLSPSKFile=/etc/zabbix/zabbix_proxy.psk
EOF
install_config "${RUNTIME_DIR}/zabbix_proxy.conf" /etc/zabbix/zabbix_proxy.conf 640 zabbix zabbix || fatal "Falha ao gravar /etc/zabbix/zabbix_proxy.conf."
log_success "Configuração do Zabbix Proxy gravada (substituição atômica com backup)."

log_info "Preparando /etc/zabbix/zabbix_agentd.conf..."
if [[ "$PROXY_IP" != "127.0.0.1" ]]; then
    AGENT_SERVERS="127.0.0.1,${PROXY_IP}"
else
    AGENT_SERVERS="127.0.0.1"
fi
cat << EOF > "${RUNTIME_DIR}/zabbix_agentd.conf"
Hostname=${AGENT_HOSTNAME}
Server=${AGENT_SERVERS}
ServerActive=127.0.0.1
ListenPort=10050
PidFile=/run/zabbix/zabbix_agentd.pid
LogFile=/var/log/zabbix/zabbix_agentd.log
LogFileSize=2
DebugLevel=3
Timeout=3
UserParameter=net.ipaddress,curl -s -L -k http://www.geset.com.br/suporte/ip.php
EOF
install_config "${RUNTIME_DIR}/zabbix_agentd.conf" /etc/zabbix/zabbix_agentd.conf 640 zabbix zabbix || fatal "Falha ao gravar /etc/zabbix/zabbix_agentd.conf."
log_success "Configuração do Zabbix Agent gravada (substituição atômica com backup)."

log_info "Preparando configuração SNMP (/etc/snmp/snmp.conf e /etc/snmp/snmpd.conf)..."
install -d -o root -g root -m 0755 /etc/snmp
printf 'mibs :\n' > "${RUNTIME_DIR}/snmp.conf"
install_config "${RUNTIME_DIR}/snmp.conf" /etc/snmp/snmp.conf 644 root root || fatal "Falha ao gravar /etc/snmp/snmp.conf."

cat << 'EOF' > "${RUNTIME_DIR}/snmpd.conf"
rocommunity cliente_snmp 127.0.0.1 .1
rocommunity cliente_snmp 192.168.0.0/16 .1
EOF
if getent group Debian-snmp >/dev/null 2>&1; then
    install_config "${RUNTIME_DIR}/snmpd.conf" /etc/snmp/snmpd.conf 640 root Debian-snmp || fatal "Falha ao gravar /etc/snmp/snmpd.conf."
else
    install_config "${RUNTIME_DIR}/snmpd.conf" /etc/snmp/snmpd.conf 644 root root || fatal "Falha ao gravar /etc/snmp/snmpd.conf."
fi
log_success "Configuração do SNMP gravada (substituição atômica com backup)."

# ==============================================================================
# 7 - REGRAS DE FIREWALL (UFW)
# ==============================================================================
ETAPA="firewall ufw"
print_header "FIREWALL UFW"

UFW_CONFIG_STATUS="UFW não instalado"
if command -v ufw >/dev/null 2>&1; then
    log_info "Aplicando regras para as portas do Zabbix, SSH e SNMP..."
    UFW_OK=1
    for rule_spec in \
        "10050/tcp|Zabbix Agent Port" \
        "10051/tcp|Zabbix Proxy Port" \
        "22/tcp|Acesso SSH Remoto" \
        "161/udp|SNMP Polling Port" \
        "1161/udp|SNMP Traps / Custom Port"; do
        port_proto="${rule_spec%%|*}"
        comment_txt="${rule_spec#*|}"
        if ! ufw allow "$port_proto" comment "$comment_txt" > "${RUNTIME_DIR}/ufw.log" 2>&1; then
            UFW_OK=0
            pendencia "Não foi possível aplicar regra UFW para ${port_proto} (${comment_txt})."
        fi
    done

    if (( UFW_OK )); then
        UFW_STATUS_OUT=$(ufw status 2>/dev/null || true)
        if grep -q '^Status: active' <<< "$UFW_STATUS_OUT"; then
            UFW_CONFIG_STATUS="Ativo (regras aplicadas)"
            log_success "Regras aplicadas e firewall UFW ativo."
        else
            UFW_CONFIG_STATUS="Regras gravadas (UFW inativo)"
            log_info "Regras gravadas no UFW (o firewall permanece inativo até ser habilitado manualmente)."
        fi
    else
        UFW_CONFIG_STATUS="Falha parcial ao aplicar regras"
    fi
else
    log_skipped "UFW não está instalado neste servidor."
fi

# ==============================================================================
# 8 - HABILITAÇÃO E INICIALIZAÇÃO DE SERVIÇOS
# ==============================================================================
ETAPA="inicialização dos serviços"
print_header "INICIALIZAÇÃO DOS SERVIÇOS"

install -d -o zabbix -g zabbix -m 0755 /run/zabbix

SERVICOS_FALHOS=0
SERVICOS=("snmpd" "zabbix-proxy" "zabbix-agent")
for servico in "${SERVICOS[@]}"; do
    log_info "Habilitando e iniciando serviço '${servico}'..."
    if ! systemctl enable "$servico" > "${RUNTIME_DIR}/svc.log" 2>&1; then
        pendencia "Não foi possível habilitar '${servico}' na inicialização."
    fi
    if systemctl restart "$servico" > "${RUNTIME_DIR}/svc.log" 2>&1 && systemctl is-active --quiet "$servico"; then
        log_success "Serviço '${servico}' ativo e em execução."
    else
        pendencia "Serviço '${servico}' não iniciou ou encontra-se inativo."
        SERVICOS_FALHOS=1
    fi
done

# Aguarda criação do arquivo SQLite3 caso tenha sido inicializado no primeiro boot do daemon
if [[ ! -f "$DB_PATH" ]] && systemctl is-active --quiet zabbix-proxy; then
    sleep 2
fi

# ==============================================================================
# 9 - RESUMO DA INSTALAÇÃO (PAINEL HÍBRIDO DASHBOARD + ÁRVORE)
# ==============================================================================
ETAPA="resumo"
print_header "RESUMO DA INSTALAÇÃO"

STATUS_PROXY=$(get_service_status zabbix-proxy)
STATUS_AGENT=$(get_service_status zabbix-agent)
STATUS_SNMP=$(get_service_status snmpd)

if [[ -f "$DB_PATH" ]]; then
    DB_STATUS="Pronto (${DB_PATH})"
    DB_COLOR="$FG_GREEN"
elif [[ "$STATUS_PROXY" == "Ativo" ]]; then
    DB_STATUS="Inicializado sob demanda pelo Proxy"
    DB_COLOR="$FG_CYAN"
else
    DB_STATUS="Aguardando início do Proxy"
    DB_COLOR="$FG_YELLOW"
fi

if (( ${#PENDENCIAS[@]} == 0 && SERVICOS_FALHOS == 0 )); then
    GERAL_TXT="Operacional"
    GERAL_COLOR="$FG_GREEN"
    GERAL_BADGE="${FG_GREEN}${BOLD}[OK]${NC}"
elif [[ "$STATUS_PROXY" == "Ativo" ]]; then
    GERAL_TXT="Concluído com pendências"
    GERAL_COLOR="$FG_YELLOW"
    GERAL_BADGE="${FG_YELLOW}${BOLD}[ATENÇÃO]${NC}"
else
    GERAL_TXT="Falha crítica no Zabbix Proxy"
    GERAL_COLOR="$FG_RED"
    GERAL_BADGE="${FG_RED}${BOLD}[CRÍTICO]${NC}"
fi

PROXY_COLOR="$FG_RED"
PROXY_BADGE="${FG_RED}${BOLD}[CRÍTICO]${NC}"
if [[ "$STATUS_PROXY" == "Ativo" ]]; then
    PROXY_COLOR="$FG_GREEN"
    PROXY_BADGE="${FG_GREEN}${BOLD}[OK]${NC}"
fi

AGENT_COLOR="$FG_YELLOW"
AGENT_BADGE="${FG_YELLOW}${BOLD}[ATENÇÃO]${NC}"
if [[ "$STATUS_AGENT" == "Ativo" ]]; then
    AGENT_COLOR="$FG_GREEN"
    AGENT_BADGE="${FG_GREEN}${BOLD}[OK]${NC}"
fi

SNMP_COLOR="$FG_YELLOW"
SNMP_BADGE="${FG_YELLOW}${BOLD}[ATENÇÃO]${NC}"
if [[ "$STATUS_SNMP" == "Ativo" ]]; then
    SNMP_COLOR="$FG_GREEN"
    SNMP_BADGE="${FG_GREEN}${BOLD}[OK]${NC}"
fi

UFW_COLOR="$FG_CYAN"
if [[ "$UFW_CONFIG_STATUS" == "Ativo (regras aplicadas)" ]]; then
    UFW_COLOR="$FG_GREEN"
elif [[ "$UFW_CONFIG_STATUS" == "Falha parcial ao aplicar regras" ]]; then
    UFW_COLOR="$FG_YELLOW"
fi

LISTA_PACOTES=$(IFS=', '; echo "${PACOTES_INSTALADOS[*]}")
HOST_SHORT=$(hostname -s 2>/dev/null || uname -n)

BOX_BORDER="──────────────────────────────────────────────────────────────────────────────"
BOX_DOUBLE="══════════════════════════════════════════════════════════════════════════════"
HDR_TEXT="  ${ARROW} RESUMO DA INSTALAÇÃO — ${HOST_SHORT}"
HDR_PAD=$((78 - ${#HDR_TEXT}))
(( HDR_PAD < 0 )) && HDR_PAD=0

printf '\n'
printf '%b┌%s┐%b\n' "${FG_CYAN}${BOLD}" "$BOX_BORDER" "$NC"
printf '%b│%b%b%s%*s%b%b│%b\n' "${FG_CYAN}${BOLD}" "$NC" "${FG_BLUE}${BOLD}" "$HDR_TEXT" "$HDR_PAD" '' "$NC" "${FG_CYAN}${BOLD}" "$NC"
printf '%b└%s┘%b\n' "${FG_CYAN}${BOLD}" "$BOX_BORDER" "$NC"

printf '  %b1. Sistema e Estado%b\n' "${FG_BLUE}${BOLD}" "$NC"
print_tree_row "├─" "Status Geral:"        "$GERAL_TXT"  "$GERAL_COLOR" "$GERAL_BADGE"
print_tree_row "├─" "Sistema Operacional:" "$OS_LABEL"   "$FG_CYAN"
print_tree_row "├─" "Banco SQLite3:"       "$DB_STATUS"  "$DB_COLOR"
print_tree_row "└─" "Versão do Script:"    "v${VERSION}" "$FG_WHITE"
printf '  %b%s%b\n' "${DIM}${FG_CYAN}" "$BOX_BORDER" "$NC"

printf '  %b2. Parâmetros e Segurança%b\n' "${FG_BLUE}${BOLD}" "$NC"
print_tree_row "├─" "Proxy Hostname:"      "$PROXY_HOSTNAME"           "$FG_GREEN"
print_tree_row "├─" "Agent Hostname:"      "$AGENT_HOSTNAME"           "$FG_GREEN"
print_tree_row "├─" "Zabbix Server:"       "$ZBX_SERVER_HOST"          "$FG_CYAN"
print_tree_row "├─" "IP Proxy Local:"      "$PROXY_IP"                 "$FG_CYAN"
print_tree_row "├─" "Identity PSK:"        "$PROXY_HOSTNAME"           "$FG_GREEN"
print_tree_row "└─" "Arquivo Chave PSK:"   "${PSK_FILE} (Modo 0600)"   "$FG_CYAN"
printf '  %b%s%b\n' "${DIM}${FG_CYAN}" "$BOX_BORDER" "$NC"

printf '  %b3. Serviços, Rede e Pacotes%b\n' "${FG_BLUE}${BOLD}" "$NC"
print_tree_row "├─" "Zabbix Proxy:"        "$STATUS_PROXY"             "$PROXY_COLOR" "$PROXY_BADGE"
print_tree_row "├─" "Zabbix Agent:"        "$STATUS_AGENT"             "$AGENT_COLOR" "$AGENT_BADGE"
print_tree_row "├─" "Serviço SNMPd:"       "$STATUS_SNMP"              "$SNMP_COLOR"  "$SNMP_BADGE"
print_tree_row "├─" "Firewall UFW:"        "$UFW_CONFIG_STATUS"        "$UFW_COLOR"

mapfile -t PKG_LINES < <(printf '%s\n' "${LISTA_PACOTES:-Nenhum}" | fold -s -w 50)
print_tree_row "├─" "Pacotes Instalados:"  "${PKG_LINES[0]:-Nenhum}"   "$FG_CYAN"
for (( idx=1; idx < ${#PKG_LINES[@]}; idx++ )); do
    printf '     %b│%b  %*s%b%s%b\n' "${DIM}${FG_CYAN}" "$NC" 23 '' "$FG_CYAN" "${PKG_LINES[$idx]}" "$NC"
done

print_tree_row "└─" "Log de Instalação:"   "/root/${LOG_FILENAME}"     "$FG_GREEN"
printf '  %b%s%b\n\n' "${FG_CYAN}${BOLD}" "$BOX_DOUBLE" "$NC"

print_alert_box "Para vincular o proxy no Zabbix Server, utilize a Identity '${PROXY_HOSTNAME}' e consulte o arquivo protegido '${PSK_FILE}' como root."

if (( ${#PENDENCIAS[@]} > 0 )); then
    printf '  %bPendências registradas (%s):%b\n' "${FG_YELLOW}${BOLD}" "${#PENDENCIAS[@]}" "$NC"
    for item in "${PENDENCIAS[@]}"; do
        printf '    %b- %s%b\n' "$FG_YELLOW" "$item" "$NC"
    done
    printf '\n'
fi

# ==============================================================================
# 10 - ARQUIVOS DE LOG DA INSTALAÇÃO (FINALIZADOR EXIT)
# ==============================================================================
ETAPA="salvamento de logs"
print_header "ARQUIVOS DE LOG DA INSTALAÇÃO"
log_info "O finalizador fechará a captura e salvará o relatório completo em /root e, quando aplicável, na home do usuário sudo."
exit 0
