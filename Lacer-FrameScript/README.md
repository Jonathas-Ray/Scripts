# Lacer-FrameScript
Scripts para automatizar as configurações do meu Linux-Acer

===============================================================================

## FrameScript01

As implementações e configurações agrupam-se em quatro eixos funcionais:

    Limpeza e Otimização: Purga bloatware e pacotes nativos inúteis, além de restaurar interfaces de gerenciamento de drivers clássicas para controle total do usuário.

    Controle e Personalização de Hardware: Substitui drivers passivos pelos módulos de engenharia reversa Linuwu-Sense e DAMX, devolvendo o controle de ventoinhas e RGB. Adicionalmente, limita a carga da bateria a 80% e reativa o mapeamento da tecla física Nitro (N).

    Estabilidade de Sistema: Injeta parâmetros de Kernel no GRUB para prevenir congelamentos de hardware (HDMI/Indirect Branch Tracking) e desativa serviços de energia conflitantes para garantir um retorno limpo da suspensão (Sleep Fix).

    Aceleração Gráfica e IA: Implementa os drivers oficiais NVIDIA 595 e CUDA de forma nativa. Instala motores de IA (Inference Snaps como DeepSeek-R1 e Gemma 3) e suporte a Web Apps, otimizando a RTX 4050 para inferência offline com agilidade de interface. 

Ação Prévia Obrigatória: Conforme as fotos do BIOS (V1.31) do seu equipamento, o script exige que o VMD Controller (Aba Main), o Fast Boot (Aba Main) e o Secure Boot (Aba Boot, liberado via Senha de Supervisor) sejam desativados manualmente para que os drivers de baixo nível acessem o silício.

Objetivo Final: Entregar um ambiente Linux estável e de alto desempenho, imune ao superaquecimento e com o hardware proprietário da Acer (teclas e GPU) 100% funcional para processamento local de Inteligência Artificial.
