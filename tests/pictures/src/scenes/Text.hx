package scenes;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
	An embedded font: alignment, leading, borders and backgrounds, and formats that change within a line.
**/
class Text extends Sprite
{
	public function new()
	{
		super();

		var field = addField(4, 4, 92, 68, "Left and wrapped at the end", TextFormatAlign.LEFT, 14);
		field.border = true;
		field.borderColor = 0x3060A0;

		field = addField(104, 4, 92, 68, "Centered\nin a field\nof 92", TextFormatAlign.CENTER, 14, 0xFFFFFF);
		field.background = true;
		field.backgroundColor = 0x305080;

		field = addField(4, 78, 92, 68, "Right\nwith leading\nand spacing", TextFormatAlign.RIGHT, 12, 0x803020);
		var format = field.getTextFormat();
		format.leading = 6;
		format.letterSpacing = 1;
		field.setTextFormat(format);

		field = addField(104, 78, 92, 68, "Big small underlined red", TextFormatAlign.LEFT, 11);
		field.setTextFormat(new TextFormat(null, 22), 0, 3);
		field.setTextFormat(new TextFormat(null, 9), 4, 9);
		field.setTextFormat(new TextFormat(null, null, null, null, null, true), 10, 20);
		field.setTextFormat(new TextFormat(null, null, 0xE00000), 21, 24);
	}

	private function addField(x:Float, y:Float, width:Float, height:Float, text:String, align:TextFormatAlign, size:Int, color:Int = 0x202020):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = new TextFormat(NotoSans.getName(), size, color, null, null, null, null, null, align);
		field.embedFonts = true;
		field.selectable = false;
		field.multiline = true;
		field.wordWrap = true;
		field.x = x;
		field.y = y;
		field.width = width;
		field.height = height;
		field.text = text;
		addChild(field);
		return field;
	}
}
