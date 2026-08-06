# Define o caminho do script de manutenção
SCRIPT_PATH="/usr/local/bin/lacer-auto-update.sh"

# 1. Criando o Script de Manutenção
sudo bash -c "cat << 'EOF' > $SCRIPT_PATH
#!/bin/bash
echo '--- [Lacer] Iniciando Manutenção de Hardware: \$(date) ---'
sudo apt update
echo '[Drivers] Verificando novos drivers...'
ubuntu-drivers devices
echo '[Firmware] Checando atualizações de firmware...'
sudo fwupdmgr get-updates && sudo fwupdmgr update
echo '[Sistema] Atualizando pacotes...'
sudo apt upgrade -y
sudo apt autoremove -y
echo '--- Manutenção Finalizada ---'
EOF" && \

# 2. Permissão de execução
sudo chmod +x $SCRIPT_PATH && \

# 3. Criando o Serviço do Systemd
sudo bash -c "cat << EOF > /etc/systemd/system/lacer-main.service
[Unit]
Description=Servico de Manutencao de Drivers Lacer

[Service]
Type=oneshot
ExecStart=$SCRIPT_PATH
StandardOutput=journal
EOF" && \

# 4. Criando o Timer Diário (roda todo dia, e se o PC estiver desligado, roda logo após ligar)
sudo bash -c "cat << EOF > /etc/systemd/system/lacer-main.timer
[Unit]
Description=Timer para manutencao diaria do Lacer

[Timer]
OnCalendar=daily
Persistent=true

[Install]
WantedBy=timers.target
EOF" && \

# 5. Ativando e iniciando o Timer
sudo systemctl daemon-reload && \
sudo systemctl enable --now lacer-main.timer && \

echo -e "\n[CONCLUÍDO] O Lacer agora vai buscar drivers e firmware automaticamente todo dia."