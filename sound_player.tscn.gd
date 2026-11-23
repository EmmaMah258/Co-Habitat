extends Node

func play_button():
	get_node("ButtonSound").play()
	
func play_cash():
	get_node("CashSound").play()
	
func play_notification():
	get_node("NotificationSound").play()
