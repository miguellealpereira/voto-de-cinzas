# Personagem para Godot 4

Execute na raiz do projeto com Blender 4.3.2. O script usa o NumPy incluído no Blender. Use somente em modo background, pois ele limpa a cena em memória.

Coloque uma única entrada em `raw/personagem.fbx` ou `raw/personagem.glb`. Mantenha as imagens externas do FBX nos caminhos relativos originais.

```bash
blender --background --python optimize_char.py
blender --background --python optimize_char.py -- --enemy
```

O primeiro comando limita o conjunto a 12.000 triângulos e o segundo a 6.000. Ambos substituem `assets/characters/char_ready.glb` ao concluir com sucesso. Se houver dois arquivos, escolha com `--input raw/personagem.glb`. Para automação, acrescente `--python-exit-code 1` antes de `--python`.

## Orientação e animação

O script usa metros e exporta +Y para cima e −Z para frente. A frente anatômica não é identificável de modo confiável apenas pelos eixos do arquivo. Após a importação no Blender, presume-se frente −Y para FBX e +Y para GLB. Escolha outro eixo com `--front=+Y`, `--front=-Y`, `--front=+X` ou `--front=-X`.

Aplique o exemplo abaixo quando um FBX já aponta para +Y no Blender e há um mapa de oclusão avulso para o único material.

```bash
blender --background --python optimize_char.py -- --input raw/personagem.fbx --front=+Y --ao raw/occlusion.png
```

Transformações estáticas de localização, rotação e escala são incorporadas às malhas independentes. O script preserva transformações necessárias à hierarquia, objetos animados, armatures e vínculos ósseos. A correção de orientação de um rig usa um nó pai. A origem não é reposicionada. O modificador Decimate atua antes do Armature. A redução protege bordas, divisões UV, arestas marcadas e pontos extremos. Malhas com shape keys ficam intactas e consomem parte do orçamento. Se a meta for inviável, o script interrompe a exportação.

Os vértices removidos deixam de ter pesos individuais. O exportador mantém as influências remanescentes, incluindo grupos adicionais. O formato FBX pode alterar nomes de ações e o Blender pode reamostrar curvas. Confira o movimento da raiz e as poses extremas no AnimationPlayer da Godot, especialmente com rigs complexos. Controles e restrições exclusivos do Blender não são controles editáveis no GLB.

## Materiais

Use materiais Principled BSDF compatíveis com glTF e mapas de normais OpenGL. O script processa imagens exportáveis, sem fazer bake de redes procedurais. O arquivo final inclui PNGs comprimidos até 1024 × 1024, mantendo a proporção das imagens independentes. O ORM usa R para oclusão, G para rugosidade e B para metalicidade. Oclusão ausente recebe branco. Se não houver textura de propriedades físicas, os valores constantes do material são mantidos. Para um mapa AO separado, use o mesmo layout UV e a mesma proporção do mapa de rugosidade e metalicidade.

O GLB final é um recurso para importação. A execução não altera automaticamente as cenas nem substitui o protagonista do jogo.

## Lobo da versão 0.28

Em uma pasta de trabalho sem char_ready.glb a preservar, execute a partir da raiz do jogo.

```bash
blender --background --python-exit-code 1 --python optimize_char.py -- --input lobo.glb --enemy --keep-pivots --budget 1850 --geometry-only
mv assets/characters/char_ready.glb assets/characters/wolf_far.glb
godot --headless --import
godot --headless -s tests/wolf.gd
```

O jogo articula Skull e Torso separadamente. Por isso mantemos a origem local de cada peça e reutilizamos o material do lobo próximo. Os GLBs de models são poses de referência. Os personagens procedurais recebem as otimizações diretamente na Godot.
