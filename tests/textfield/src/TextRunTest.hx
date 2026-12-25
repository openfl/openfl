package;

import openfl.errors.ArgumentError;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextRun;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class TextRunTest extends Test
{
	private function show(runs:Array<TextRun>):String
	{
		return [for (run in runs) run.beginIndex + "-" + run.endIndex + ":" + run.textFormat.size].join(" ");
	}

	private function createField():TextField
	{
		var textField = new TextField();
		textField.multiline = true;
		textField.defaultTextFormat = new TextFormat("Arial", 12);
		textField.text = "0123456789";
		return textField;
	}

	private function assertThrows(textField:TextField, beginIndex:Int, endIndex:Int):Void
	{
		for (call in [
			function():Dynamic return textField.getTextRuns(beginIndex, endIndex),
			function():Dynamic return textField.getXMLText(beginIndex, endIndex)
		])
		{
			try
			{
				call();
				Assert.fail('$beginIndex, $endIndex');
			}
			catch (error:ArgumentError)
			{
				Assert.equals(2005, error.errorID);
			}
		}
	}

	public function test_new_()
	{
		var format = new TextFormat();
		var run = new TextRun(1, 2, format);
		Assert.equals(1, run.beginIndex);
		Assert.equals(2, run.endIndex);
		Assert.equals(format, run.textFormat);
		run.beginIndex = 3;
		run.endIndex = 4;
		run.textFormat = null;
		Assert.equals(3, run.beginIndex);
		Assert.equals(4, run.endIndex);
		Assert.isNull(run.textFormat);
	}

	public function test_getTextRuns()
	{
		var textField = createField();
		Assert.equals("0-10:12", show(textField.getTextRuns()));

		textField.setTextFormat(new TextFormat(null, 20), 2, 5);
		Assert.equals("0-2:12 2-5:20 5-10:12", show(textField.getTextRuns()));
		Assert.equals("3-5:20 5-7:12", show(textField.getTextRuns(3, 7)));
		Assert.equals("3-4:20", show(textField.getTextRuns(3, 4)));
		Assert.equals("0-2:12", show(textField.getTextRuns(0, 2)));
		Assert.equals("5-10:12", show(textField.getTextRuns(5)));
	}

	// Ranges that look the same are one run
	public function test_getTextRuns_equalFormats()
	{
		var textField = createField();
		textField.setTextFormat(new TextFormat(null, 20), 2, 5);
		textField.setTextFormat(new TextFormat(null, 20), 5, 8);
		Assert.equals("0-2:12 2-8:20 8-10:12", show(textField.getTextRuns()));

		textField.setTextFormat(new TextFormat(null, 12), 0, 10);
		Assert.equals("0-10:12", show(textField.getTextRuns()));
	}

	// Each property of the format alone makes another run
	public function test_getTextRuns_differentFormats()
	{
		var formats = [for (i in 0...17) new TextFormat()];
		formats[0].font = "Times New Roman";
		formats[1].size = 13;
		formats[2].color = 0x112233;
		formats[3].bold = true;
		formats[4].italic = true;
		formats[5].underline = true;
		formats[6].url = "a";
		formats[7].target = "b";
		formats[8].letterSpacing = 3;
		formats[9].kerning = true;
		formats[10].align = openfl.text.TextFormatAlign.RIGHT;
		formats[11].leftMargin = 4;
		formats[12].rightMargin = 5;
		formats[13].indent = 6;
		formats[14].leading = 7;
		formats[15].blockIndent = 8;
		formats[16].bullet = true;

		for (i in 0...formats.length)
		{
			var textField = createField();
			textField.text = "0123\n5678\n";
			textField.setTextFormat(formats[i], 0, 5);
			Assert.equals(2, textField.getTextRuns().length, 'format $i');
		}

		var textField = createField();
		textField.text = "0123\n5678\n";
		var format = new TextFormat();
		format.tabStops = [10, 20];
		textField.setTextFormat(format, 0, 5);
		Assert.equals(2, textField.getTextRuns().length);
	}

	public function test_getTextRuns_range()
	{
		var textField = createField();
		Assert.equals("", show(textField.getTextRuns(0, 0)));
		Assert.equals("", show(textField.getTextRuns(3, 3)));
		Assert.equals("", show(textField.getTextRuns(10, 11)));
		Assert.equals("9-10:12", show(textField.getTextRuns(9, 50)));
		Assert.equals("", show(textField.getTextRuns(-5, 0)));
		Assert.equals("0-2:12", show(textField.getTextRuns(-5, 2)));
		assertThrows(textField, 11, 11);
		assertThrows(textField, -5, -2);
		assertThrows(textField, 5, 4);
	}

	public function test_getTextRuns_empty()
	{
		var textField = new TextField();
		Assert.equals("", show(textField.getTextRuns()));
		Assert.equals("", show(textField.getTextRuns(0, 5)));
		assertThrows(textField, 0, -1);
		assertThrows(textField, 1, 2);
	}

	// Line breaks do not end a run
	public function test_getTextRuns_lines()
	{
		var textField = createField();
		textField.text = "ab\ncd";
		Assert.equals("0-5:12", show(textField.getTextRuns()));
	}

	public function test_getTextRuns_copies()
	{
		var textField = createField();
		var run = textField.getTextRuns()[0];
		run.textFormat.size = 30;
		run.endIndex = 5;
		Assert.equals("0-10:12", show(textField.getTextRuns()));
		Assert.equals(12, textField.getTextFormat(0, 1).size);
	}
}
