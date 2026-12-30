package scenes;

import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
	Where text goes: autoSize, indents and margins, bullets, justified lines, and a field that is scrolled.
**/
class TextLayouts extends Cells
{
	public function new()
	{
		super(2, 3);

		var format = new TextFormat(NotoSans.getName(), 11, 0x202020);
		var field = addField("In the middle", format, TextFieldAutoSize.CENTER);

		field = addField("At the right end", format, TextFieldAutoSize.RIGHT);

		var indented = new TextFormat(NotoSans.getName(), 10, 0x204080);
		indented.indent = 12;
		indented.leftMargin = 6;
		indented.rightMargin = 20;
		field = addField("Indented first line with margins on both sides", indented);

		var justified = new TextFormat(NotoSans.getName(), 10, 0x802040);
		justified.align = TextFormatAlign.JUSTIFY;
		field = addField("Justified lines reach from one side to the other side", justified);

		var list = new TextFormat(NotoSans.getName(), 10, 0x206040);
		list.bullet = true;
		field = addField("First\nSecond\nThird", list);

		field = addField("Line 1\nLine 2\nLine 3\nLine 4\nLine 5", format);
		field.scrollV = 3;
	}

	private function addField(text:String, format:TextFormat, autoSize:TextFieldAutoSize = null):TextField
	{
		var field = new TextField();
		field.defaultTextFormat = format;
		field.embedFonts = true;
		field.selectable = false;
		field.multiline = true;
		field.wordWrap = autoSize == null;
		field.border = true;
		field.borderColor = 0xB0B0B0;
		field.width = 92;
		field.height = 44;
		add(field);
		field.x -= 46;
		field.y -= 22;
		if (autoSize != null) field.autoSize = autoSize;
		field.text = text;
		return field;
	}
}
