# Voto de Cinzas
 
[Baixar APK Android 0.5](https://github.com/miguellealpereira/voto-de-cinzas/raw/refs/heads/main/android/Voto-de-Cinzas.apk) · [Versão 0.4](https://github.com/miguellealpereira/voto-de-cinzas/raw/55f2419/android/Voto-de-Cinzas.apk) · [Versão 0.3](https://github.com/miguellealpereira/voto-de-cinzas/raw/3c443c1/android/Voto-de-Cinzas.apk) · [Versão 0.2](https://github.com/miguellealpereira/voto-de-cinzas/raw/b1440a5/android/Voto-de-Cinzas.apk) · [Versão 0.1](https://github.com/miguellealpereira/voto-de-cinzas/raw/1d06832/android/Voto-de-Cinzas.apk)

A cada atualização do jogo, publique o código e o APK assinado juntos no GitHub. Mantenha o caminho android/Voto-de-Cinzas.apk, atualize os links e confira o arquivo publicado. Guarde as chaves de assinatura fora do repositório.

Duelo 3D no Santuário do Eclipse. Abra project.godot na Godot 4.7.2 e pressione F5. O jogo usa o renderizador de compatibilidade.

No Android, jogue na horizontal. Arraste o controle à esquerda para andar. A mira acompanha o Guardião. Golpeie perto dele, saia do círculo ou use Esquiva no fim da preparação. Guarde energia para a segunda fase. Cada uma das três curas leva 0,75 segundo.

No computador use Enter, WASD, J para golpear, Espaço para esquivar e E para curar.

Os modelos editáveis em models são cópias estáticas em GLB. As malhas e animações em jogo vêm de actor.gd. A catedral é construída por arena.gd. O código do combate fica em main.gd e a interface em hud.gd.

Para Android, instale os modelos de exportação oficiais da versão da Godot e configure o SDK Android e Java no editor. O preset Android gera um APK sem assinatura. Assine com apksigner usando sua própria chave antes da instalação. Não inclua chaves no Git.

Engine Godot sob licença MIT. https://godotengine.org/license/

## Atlas de Véspera • 0.5

Abra MAPA ou pressione M fora da luta contra o Guardião. Toque em uma das nove regiões e escolha Marcar na bússola. O indicador mostra a direção em linha reta. Contorne a catedral pelo lado de fora para evitar o duelo. Para uma primeira expedição, siga ao sul pela estrada atrás da brasa até Campos de Cinza.

Mantenha o controle de movimento no limite para acelerar fora da área inicial. Em estradas, a velocidade máxima é de 19,5 m/s. Aproxime-se do centro do santuário e use Acender farol para ganhar 120 almas e desbloquear a viagem rápida. Só é possível viajar para santuários descobertos e longe de inimigos. Ao reabrir o jogo ou morrer, você retorna ao último santuário ativado, não à posição exata em que saiu.

O terreno procedural mede 10 × 10 km no plano horizontal, considerando uma unidade da Godot como um metro. Os limites são ±5000 em X e Z. O jogo carrega até 49 setores de 80 m por vez. Véspera mantém a catedral e a fortaleza originais. Nas outras regiões, os faróis e a paisagem variam por bioma. As ruínas menores nos cruzamentos usam modelos repetidos, guardas e fragmentos coletáveis uma vez por ponto. O atlas é esquemático.

Para testar os limites e a persistência, execute `godot --headless --script tests/world.gd`. Para simular uma corrida contínua da saída sul até o próximo santuário, execute `godot --headless --script tests/road.gd`.

## Movimento e atmosfera • 0.4

O cavaleiro agora usa pernas articuladas com apoio dos pés calculado pelo deslocamento. A câmera acompanha a aceleração e as curvas. O arco da espada segue a ponta da lâmina. O áudio de vento, passos, rolamento e impacto é gerado em atmosphere.gd.

O vale ganhou ruínas, memoriais, vegetação, serras ao fundo, cinzas suspensas e iluminação de luar. O amanhecer e os dados de progresso da 0.3 foram preservados. Para atualizar, instale o APK sobre o anterior sem desinstalar.

## Fortaleza de Véspera • 0.3

Siga a bússola até a vela e explore as trilhas que contornam a catedral. Reúna as três memórias azuis e derrote o Guardião. Com as duas condições cumpridas, interaja com o altar na fortaleza do norte para trazer o amanhecer.

O Sentinela golpeia perto dele após 0,84 s e causa 17 de dano. A Sineira marca sua posição e ataca após 1,17 s por 21 de dano. Ambos têm 1,28 s de recuperação. A Dívida acelera esses tempos em 15%. Cada vitória sobre um inimigo comum rende 35 almas ou 70 com Dívida.

Cada reforço no altar custa 80 almas e concede 4 de dano adicional por golpe, até o nível 5. Ao morrer, retorne ao marcador dourado para resgatar as almas. Outra morte substitui a perda. Descansar na brasa restaura vida e poções e traz os inimigos comuns de volta.

O salvamento automático local guarda suas almas, perdas, memórias, objetos, Dívida, reforços, vitória e amanhecer. Ao reabrir, você volta ao ponto de descanso com os inimigos comuns vivos. Desinstalar o aplicativo pode apagar o progresso.

Teste de progresso com Godot 4.7.2

    godot --headless --script tests/progress.gd

## Vale de Véspera • 0.2

Na entrada do vale, siga em frente até a vela. Para girar a câmera, arraste uma área livre ou use Q e R. F interage com objetos próximos. Pegue a vela antes de entrar na arena. C gasta uma poção e revela a ponte e o relicário a leste por 20 segundos. O anel acrescenta 10 de dano pesado. A brasa ao sul repõe poções e vida.

O sino a oeste acelera as ações do chefe em 15% e dobra as almas do chefe e das memórias. Toque novamente para silenciar. A partir de 0.3 as almas podem ser gastas no altar.

P apara por 0,24 segundo por 14 de energia. Um aparo bem-sucedido guarda um Eco que soma 38 ao próximo golpe pesado que acertar. H gasta 32 para causar 42 de dano base. Após a vitória, continue no vale.

Teste automatizado com Godot 4.7.2 no diretório do projeto

    godot --headless --script tests/vale.gd
