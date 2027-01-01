# Cavaleiro jogável

Abra o projeto na Godot 4.7.2. A cena em assets/characters/knight.tscn monta o modelo de actor.gd ao executar. O arquivo char_ready.glb não estava disponível. Os ossos auxiliares RightHand, LeftHand e Chest seguem os controles de IK do personagem procedural.

O controlador main.gd resolve movimento no terreno e chama animate(velocidade, segundos_de_ataque_restantes, segundos_de_rolagem_restantes, pesado, delta) a cada passo de física. AnimationTree avança manualmente e alimenta as poses com a fase normalizada. Idle, Walk e Run acompanham a velocidade. DodgeRoll dura 0,44 s e HitStagger dura 0,23 s.

| Estado | Duração | Hitbox ativa | Impacto |
|---|---|---|---|
| LightAttack | 0,50 s | 40% até antes de 66% | 0,25 s |
| HeavyAttack | 0,86 s | 47% até antes de 71% | 0,49 s |

A hurtbox do jogador usa a camada 2 e fica indisponível na rolagem. A arma monitora a camada 3 (máscara 4). O combate prioriza contatos físicos ao selecionar um alvo entre inimigos próximos. A assistência por distância continua ativa para compensar amostras perdidas entre quadros. O dano é aplicado uma vez no instante de impacto. Os inimigos continuam usando os próprios testes de alcance para atingir o cavaleiro.

Use equip_weapon(cena, comprimento_em_metros) e equip_shield(cena) com PackedScene de raiz Node3D e origem no punho. A lâmina se estende em +Y local. Passar null restaura a espada ou remove o escudo. O escudo equipado é visual e a defesa usa a mecânica existente de aparo.

O material opaco usa ORMMaterial3D com o atlas pbr/orm.png e luz de borda sutil. As juntas usam StandardMaterial3D simples. Os efeitos emissivos da lâmina são independentes.

Execute o teste com `godot --headless -s tests/knight.gd`.
