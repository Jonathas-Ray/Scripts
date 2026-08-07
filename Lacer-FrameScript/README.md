# Lacer-FrameScript
Scripts para automatizar as configurações do meu Linux-Acer

===============================================================================

## FrameScript01

As implementações e configurações agrupam-se em quatro eixos funcionais:

    Limpeza e Otimização: Purga bloatware e pacotes nativos inúteis, além de restaurar interfaces de gerenciamento de drivers clássicas para controle total do usuário.

    Controle e Personalização de Hardware: Substitui o driver passivo acer_wmi pelos módulos de engenharia reversa Linuwu-Sense e DAMX, devolvendo o controle de ventoinhas e RGB, e reativa o mapeamento da tecla física Nitro (N). O Linuwu-Sense é registrado no DKMS para ser reconstruído automaticamente a cada atualização de kernel (o mesmo mecanismo já usado pelo driver NVIDIA), evitando que ele "suma" depois de um `apt upgrade`. O limite de carga da bateria em 80% é assumido nativamente pelo firmware/DAMX, sem necessidade de configuração manual via script.

    Estabilidade de Sistema: Injeta parâmetros de Kernel no GRUB para prevenir congelamentos de hardware (HDMI/Indirect Branch Tracking) e desativa serviços de energia conflitantes para garantir um retorno limpo da suspensão (Sleep Fix).

    Aceleração Gráfica e Ferramentas de IA: Implementa os drivers oficiais NVIDIA 595 e CUDA de forma nativa. Sobe o Fooocus (Stable Diffusion) via Docker com passthrough de GPU, e instala o Claude Code CLI para uso do terminal — sem nenhuma chave/senha embutida no script (autenticação é feita manualmente pelo usuário na primeira execução).

Ação Prévia Obrigatória (apenas em instalação do zero): Conforme as fotos do BIOS (V1.31) do equipamento, o script exige que o VMD Controller (Aba Main), o Fast Boot (Aba Main) e o Secure Boot (Aba Boot, liberado via Senha de Supervisor) sejam desativados manualmente para que os drivers de baixo nível acessem o silício. Ver detalhes em `FrameScript01/FrameScript01.md`.

Objetivo Final: Entregar um ambiente Linux estável e de alto desempenho, imune ao superaquecimento, com o hardware proprietário da Acer (teclas e GPU) 100% funcional e resiliente a atualizações de kernel.
