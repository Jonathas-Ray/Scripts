# FrameScript01
📦 1. O que é Baixado, Implementado e Configurado

As modificações são organizadas em quatro eixos funcionais estratégicos e cumulativos:
Eixo A: Limpeza, Preparação e Interface (Debloat & UI)

    Removido: Bloatware nativo do Ubuntu e pacotes inúteis do GNOME (Mahjongg, Sudoku, Mines, etc.) para reduzir a latência e processos em segundo plano.

    Restaurado: Instalação da interface clássica de gerenciamento de drivers (software-properties-gtk), removida nativamente no Ubuntu 26.04, devolvendo o controle total ao usuário.

    Dependências: Cabeçalhos do Kernel 7.0 (linux-headers), compiladores (build-essential) e ferramentas de injeção dinâmica de drivers (dkms).

Eixo B: Controle de Hardware (Térmica e RGB)

    Removido: O driver passivo acer_wmi que impede o controle manual das ventoinhas e causa thermal throttling (superaquecimento). 

    Implementado (DAMX Suite):

        Linuwu-Sense: Módulo de kernel de engenharia reversa (0x7375646F/Linuwu-Sense) para controle de hardware de baixo nível — ventoinhas, RGB do teclado, tecla Nitro e sensores.

        Interface DAMX: Painel gráfico (DAMX-Daemon) para gerenciar curvas de ventoinha (Eco, Balanced, Turbo) e cores do teclado. 

        Nitro Key: Reativação do mapeamento da tecla física "N" para abrir o painel térmico instantaneamente. 

        DKMS: O Linuwu-Sense é registrado no DKMS (`linuwu-sense`, versão `1.0`) logo após a instalação inicial. Isso é necessário porque o instalador oficial do DAMX compila o módulo apenas para o kernel em uso no momento e não usa DKMS — a cada atualização de kernel o `.ko` fica obsoleto e o DAMX-Daemon passa a reportar "Detected laptop type: UNKNOWN". Com o DKMS, o módulo é reconstruído automaticamente a cada novo kernel, do mesmo jeito que já acontece com o driver da NVIDIA.

    Bateria: O limite de carga em ~80% é assumido nativamente pelo firmware/DAMX nesta máquina — não depende de nenhum arquivo `/etc/modprobe.d/acer-wmi-battery.conf` criado pelo script (esse arquivo, se existir, é removido para não conflitar com o controle nativo).

Eixo C: Estabilidade de Sistema (O Valor do Risco)

    GRUB Tuning: Injeção dos parâmetros ibt=off e nvidia-drm.modeset=1 para prevenir congelamentos de teclado/monitor e garantir estabilidade total em telas externas via HDMI. 

    Sleep Fix: Desativação dos serviços de energia da NVIDIA (nvidia-suspend, nvidia-hibernate) que causam a falha de "tela preta" ao retornar da suspensão nos modelos Nitro. 

Eixo D: Aceleração Gráfica e Ferramentas de IA

    NVIDIA Pro: Instalação nativa do Driver 595 e do CUDA Toolkit diretamente dos repositórios oficiais da Canonical. O script também garante que `/usr/local/cuda/bin` (onde fica o `nvcc`) esteja no PATH, já que o pacote não faz isso sozinho.

    Fooocus: Interface de geração de imagem (Stable Diffusion) rodando via Docker Compose (`~/fooocus-docker`), com passthrough de GPU (NVIDIA Container Toolkit) e modo `--always-low-vram`, acessível em `http://localhost:7865`.

    Claude Code CLI: Instalado via `nvm`/`npm` (`@anthropic-ai/claude-code`). Nenhuma chave de API, token ou senha é gravada pelo script — a autenticação é feita manualmente pelo usuário (`claude`) na primeira execução, via login no navegador.

    Removido do escopo: os snaps de inferência local (DeepSeek-R1, Gemma 3, lemonade-server/-desktop) saíram do script — esse eixo será reconstruído do zero em uma iteração futura.

⚙️ 2. O que fazer ANTES (Configuração do BIOS V1.31)

O script opera no nível do sistema, mas não pode alterar travas físicas do firmware. Baseado na análise das fotos do seu BIOS, estes passos são obrigatórios:

    Aceda ao BIOS: Pressione F2 repetidamente ao ligar o portátil.

    Aba Main (Imagem 1):

        Pressione Ctrl + S para exibir o VMD Controller.

        Mude de Enabled (Laranja) para Disabled (Cinza). Isso ativa o modo AHCI e permite que o Linux detete o seu SSD. 

        Mude o Fast Boot para Disabled (Cinza). 

    Aba Security (Imagem 3): Certifique-se de que a Supervisor Password esteja definida (conforme sua foto, ela já está configurada).

    Aba Boot (Ação Obrigatória): Mude o Secure Boot para Disabled. Sem isto, o Kernel bloqueará o driver NVIDIA e o módulo de ventoinhas. 

    Salve as alterações com F10 e instale o Ubuntu 26.04.

🚀 3. O que fazer DURANTE (Execução do Script)

Com o sistema instalado e conectado à internet, transfira o arquivo FrameScript01.sh para a sua máquina.

    Dê permissão de execução: chmod +x FrameScript01.sh

    Execute: ./FrameScript01.sh

    ⚠️ AVISO: Na etapa de build/instalação do Linuwu-Sense e do download da imagem Docker do Fooocus o terminal pode parecer "parado" por alguns minutos. Aguarde a mensagem de conclusão. 

🔍 4. O que fazer DEPOIS (Auditoria e Calibração)

    Reiniciar: Passo fundamental para que os parâmetros de estabilidade (ibt=off) e os drivers de vídeo assumam o controle físico. 

    Verificar Integridade: Execute o script de auditoria gerado automaticamente:
    ~/verificar_sistema.sh

        Este script checa se a GPU 595 está ativa, se o módulo térmico (Linuwu-Sense) carregou, se o DAMX-Daemon está online, se o container do Fooocus está rodando e se o Claude Code CLI está instalado. Ele tenta recarregar o módulo térmico via `modprobe` automaticamente se detectar falha, e indica o comando de DKMS a rodar caso o módulo esteja ausente para o kernel atual.

    Calibrar Ventoinhas: Abra o aplicativo DAMX, vá à aba Advanced e defina o "Fan Speed Range" (geralmente entre 128-512 ou 512-2560). 

    Auditar Logs: Em caso de comportamento inesperado, consulte o arquivo .log gerado na pasta do script para rastrear erros de execução.
