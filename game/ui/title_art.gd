class_name Masthead
extends Control

var portrait := false
var center := Vector2.ZERO
var mark := 1.

func _draw() -> void:
	var f := Ink.font(3)
	var fs := roundi(mark*97.)
	var w := mark*380.
	var x := center.x-w*.5
	var top := center.y-mark*36.
	for i in 2:
		var line := "BOAT" if i==0 else "WAVE"
		var s := int(fs*(1.08 if i==0 else 1.))
		var p := Vector2(x,top+mark*i*83.)
		for offset in [6.,3.]:
			Ink.text(self,p+Vector2(.5,offset)*mark,line,s,Color("103a42"),3,HORIZONTAL_ALIGNMENT_CENTER,w)
		Ink.text(self,p,line,s,Ink.PAPER if i==0 else Ink.GOLD,3,HORIZONTAL_ALIGNMENT_CENTER,w)
	var emblem := Vector2(center.x,top-72.*mark)
	Ink.icon(self,"compass",emblem,35.*mark,Ink.PAPER)
	for s: float in [-1.,1.]:
		draw_line(emblem+Vector2(26,0)*s*mark,emblem+Vector2(107,0)*s*mark,Color(Ink.PAPER,.65),1.5*mark,true)
		draw_circle(emblem+Vector2(111,0)*s*mark,2.*mark,Ink.GOLD)
	var base := Vector2(center.x,center.y+102.*mark)
	for i in 2:
		var line := PackedVector2Array()
		for j in 51:
			line.append(base+Vector2((j-25)*3.6, i*6.+sin(j*PI/12.5)*4.)*mark)
		draw_polyline(line,Ink.MINT,1.75*mark,true)
