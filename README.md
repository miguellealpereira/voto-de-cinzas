# Voto de Cinzas
 
[Baixar APK Android 0.2](https://github.com/miguellealpereira/voto-de-cinzas/raw/refs/heads/main/android/Voto-de-Cinzas.apk) · [Versão 0.1](https://github.com/miguellealpereira/voto-de-cinzas/raw/1d06832/android/Voto-de-Cinzas.apk)

A cada atualização do jogo, publique o código e o APK assinado juntos no GitHub. Mantenha o caminho android/Voto-de-Cinzas.apk, atualize os links e confira o arquivo publicado. Guarde as chaves de assinatura fora do repositório.

Duelo 3D no Santuário do Eclipse. Abra project.godot na Godot 4.7.2 e pressione F5. O jogo usa o renderizador de compatibilidade.

No Android, jogue na horizontal. Arraste o controle à esquerda para andar. A mira acompanha o Guardião. Golpeie perto dele, saia do círculo ou use Esquiva no fim da preparação. Guarde energia para a segunda fase. Cada uma das três curas leva 0,75 segundo.

No computador use Enter, WASD, J para golpear, Espaço para esquivar e E para curar.

Os modelos editáveis em models são cópias estáticas em GLB. As malhas e animações em jogo vêm de actor.gd. A catedral é construída por arena.gd. O código do combate fica em main.gd e a interface em hud.gd.

Para Android, instale os modelos de exportação oficiais da versão da Godot e configure o SDK Android e Java no editor. O preset Android gera um APK sem assinatura. Assine com apksigner usando sua própria chave antes da instalação. Não inclua chaves no Git.

Engine Godot sob licença MIT. https://godotengine.org/license/

## Vale de Véspera • 0.2

Na entrada do vale, siga em frente até a vela. Para girar a câmera, arraste uma área livre ou use Q e R. F interage com objetos próximos. Pegue a vela antes de entrar na arena. C gasta uma poção e revela a ponte e o relicário a leste por 20 segundos. O anel acrescenta 10 de dano pesado. A brasa ao sul repõe poções e vida.

O sino a oeste acelera as ações do chefe em 15% e dobra as almas do chefe e das memórias. Toque novamente para silenciar. As almas são um placar da sessão. O progresso não é salvo ao fechar.

P apara por 0,24 segundo por 14 de energia. Um aparo bem-sucedido guarda um Eco que soma 38 ao próximo golpe pesado que acertar. H gasta 32 para causar 42 de dano base. Após a vitória, continue no vale.

Teste automatizado com Godot 4.7.2 no diretório do projeto

    godot --headless --script tests/vale.gd
