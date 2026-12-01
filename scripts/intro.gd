extends AcceptDialog
const PAGES = ["W zaczątkach świata za czasów Ymira\nNi piasku, ni morza, ni chłodnych bałwanów,\nNie było ziemi i nie było niebios,\nNi traw nie było — lecz czeluść otchłani.","Na północy panował lodowy Niflheim, na południu płonął Muspellheim. Z topniejącego lodu narodził się Ymir, ojciec lodowych gigantów, oraz krowa Aundumla.","Odyn, Wili i We stworzyli świat z ciała Ymira. Z jego kości powstały góry, z krwi morza, a z czaszki niebo.","Bogowie wznieśli Asgard i połączyli go z ziemią Tęczowym Mostem. Nad światem rozpostarł konary Yggdrasil, Drzewo Życia.","Loki, przykuty do skały, czekał na nadejście ostatniej bitwy. Jego potomstwo — Hela, Fenris i Jormungandr — zwiastowało zagładę.","Nadchodzi Ragnarök. Surtur prowadzi płomiennych gigantów, Thrym lodowych. Loki zrywa kajdany. Rozpoczyna się bitwa o los świata."]
var page := 0
func _ready() -> void:
    title = "VIKING GODS — Ragnarök"
    get_ok_button().text = "Dalej"
    confirmed.connect(_advance)
    add_cancel_button("Pomiń intro")
    _show_page()
func _show_page() -> void:
    dialog_text = PAGES[page]
    popup_centered(Vector2i(720,300))
func _advance() -> void:
    page += 1
    if page < PAGES.size():
        call_deferred("_show_page")
    else:
        queue_free()
