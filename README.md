# Voto de Cinzas

Duelo 3D no Santuário do Eclipse. Abra project.godot na Godot 4.7.2 e pressione F5. O jogo usa o renderizador de compatibilidade.

No Android, jogue na horizontal. Arraste o controle à esquerda para andar. A mira acompanha o Guardião. Golpeie perto dele, saia do círculo ou use Esquiva no fim da preparação. Guarde energia para a segunda fase. Cada uma das três curas leva 0,75 segundo.

No computador use Enter, WASD, J para golpear, Espaço para esquivar e E para curar.

Os modelos editáveis em models são cópias estáticas em GLB. As malhas e animações em jogo vêm de actor.gd. A catedral é construída por arena.gd. O código do combate fica em main.gd e a interface em hud.gd.

Para Android, instale os modelos de exportação oficiais da versão da Godot e configure o SDK Android e Java no editor. O preset Android gera um APK sem assinatura. Assine com apksigner usando sua própria chave antes da instalação. Não inclua chaves no Git.

Engine Godot sob licença MIT. https://godotengine.org/license/
