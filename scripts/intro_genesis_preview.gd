extends Control
## Standalone preview: no board, no production assets beyond the existing intro dependencies.
const Intro = preload("res://scripts/intro.gd")

func _ready() -> void:
    var intro := Intro.new()
    var tree := get_tree()
    intro.tree_exited.connect(tree.quit)
    add_child(intro)
    intro._toggle_review()
    intro._seek_shot(0,0.0)
