# FrameScript01
📦 1. O que é Baixado, Implementado e Configurado

As modificações são organizadas em quatro eixos funcionais estratégicos e cumulativos:
Eixo A: Limpeza, Preparação e Interface (Debloat & UI)

    Removido: Bloatware nativo do Ubuntu e pacotes inúteis do GNOME (Mahjongg, Sudoku, Mines, etc.) para reduzir a latência e processos em segundo plano.

    Restaurado: Instalação da interface clássica de gerenciamento de drivers (software-properties-gtk), removida nativamente no Ubuntu 26.04, devolvendo o controle total ao usuário.

    Dependências: Cabeçalhos do Kernel 7.0 (linux-headers), compiladores (build-essential) e ferramentas de injeção dinâmica de drivers (dkms).

Eixo B: Controle de Hardware (Térmica, RGB e Bateria)

    Removido: O driver passivo acer_wmi que impede o controle manual das ventoinhas e causa thermal throttling (superaquecimento). 

    Implementado (DAMX Suite):

        Linuwu-Sense: Módulo de kernel de engenharia reversa para controle de hardware de baixo nível. 

        Interface DAMX: Painel gráfico para gerenciar curvas de ventoinha (Eco, Balanced, Turbo) e cores do teclado. 

        Nitro Key: Reativação do mapeamento da tecla física "N" para abrir o painel térmico instantaneamente. 

    Configurado: Limite físico de carga da bateria travado em 80% via kernel (enable_health_mode=1) para preservar a vida útil das células químicas. 

Eixo C: Estabilidade de Sistema (O Valor do Risco)

    GRUB Tuning: Injeção dos parâmetros ibt=off e nvidia-drm.modeset=1 para prevenir congelamentos de teclado/monitor e garantir estabilidade total em telas externas via HDMI. 

    Sleep Fix: Desativação dos serviços de energia da NVIDIA (nvidia-suspend, nvidia-hibernate) que causam a falha de "tela preta" ao retornar da suspensão nos modelos Nitro. 

Eixo D: Aceleração Gráfica, IA e Produtividade

    NVIDIA Pro: Instalação nativa do Driver 595 e do CUDA Toolkit diretamente dos repositórios oficiais da Canonical.

    Inference Snaps: Implementação do DeepSeek-R1 (Beta) e Gemma 3, pré-configurados para detectar e usar os núcleos Tensor da RTX 4050 automaticamente. 

    Web Apps: Suporte nativo a PWAs para fixar ferramentas de IA no dock como aplicativos, simulando a agilidade do FydeOS. 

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

    ⚠️ AVISO CRÍTICO: Na etapa de instalação da IA, o terminal parecerá "parado" por vários minutos. Não pressione CTRL+C. O sistema está baixando GigaBytes de modelos de linguagem (DeepSeek/Gemma). Aguarde a mensagem de conclusão. 

🔍 4. O que fazer DEPOIS (Auditoria e Calibração)

    Reiniciar: Passo fundamental para que os parâmetros de estabilidade (ibt=off) e os drivers de vídeo assumam o controle físico. 

    Verificar Integridade: Execute o script de auditoria gerado automaticamente:
    ./verificar_sistema.sh

        Este script checa se a GPU 595 está ativa, se o módulo térmico carregou e se os serviços de IA estão online. Ele possui lógica de auto-reparo para falhas comuns.

    Calibrar Ventoinhas: Abra o aplicativo DAMX, vá à aba Advanced e defina o "Fan Speed Range" (geralmente entre 128-512 ou 512-2560). 

    Auditar Logs: Em caso de comportamento inesperado, consulte o arquivo .log gerado na pasta do script para rastrear erros de execução.
