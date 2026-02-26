## ChronoAdjacentVFX.gd — Particle emitter stub for ChronoAdjacent abilities.
## Visual description: Clock-face motifs, golden slow-mo trails
## Phase 11 replaces these stub particles with full GPUParticles3D configs,
## custom shaders, and per-ability sub-emitters.
## The color is the brand tint for this category/branch.
extends GPUParticles3D

const BRAND_COLOR: Color = Color(1.0, 0.85, 0.2, 1.0)

func _ready() -> void:
    amount    = 40
    lifetime  = 0.8
    one_shot  = true
    explosiveness = 0.6
    emitting  = false
    # Phase 11: assign process_material here.

## Trigger a one-shot burst at world position.
func burst(world_pos: Vector3) -> void:
    global_position = world_pos
    restart()
    emitting = true
