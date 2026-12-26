package;

#if !flash
import openfl.text.TextFormat;
import openfl.text._internal.TextFieldLayout;
import openfl.text._internal.TextFormatRange;
import openfl.text._internal.TextUnicode;
import utest.Assert;
import utest.Test;

/**
	Texts of a TextField, each written as one string, with the font in OpenFL's assets folder embedded. The values are what
	AIR 32 gives for the same file.

	First comes the field, as in `w80 wrap align=justify indent=5`: its width, whether it wraps or is an input field, and what
	its formats have in common. After each "|" a text follows, with its size, `l` and a letterSpacing if it has one of its own,
	":" and the text as `LineCase.getText()` reads it. `default` is the size that the default format has, if it is not that of
	the first text.

	The values are the textWidth and textHeight, and then for each line where it begins, how long it is, its x, width, ascent,
	descent and leading, the left side of each character, "." for one that has none, and the right side of the last.
**/
class FieldCasesTest extends Test
{
	// a browser gives the widths of letters without the rounding of a SWF's font
	private static inline var TOLERANCE:Float = #if (js && html5) 1.5 #else 0.011 #end;

	public function setup()
	{
		TestFonts.register();
	}

	public function teardown()
	{
		TestFonts.restore();
	}

	private function check(cases:Map<String, String>, ?pos:haxe.PosInfos):Void
	{
		for (spec in cases.keys())
		{
			var expected = cases[spec].split("; "), lines = getLines(spec), isSame = expected.length == lines.length;
			for (i in 0...expected.length) if (isSame && !isNear(expected[i].split(" "), lines[i])) isSame = false;
			var found = [
				for (line in lines) [for (value in line) value == null ? "." : Std.string(Math.round(value * 100) / 100)].join(" ")
			].join("; ");
			Assert.isTrue(isSame, "\"" + spec + "\" is \"" + found + "\" and not \"" + cases[spec] + "\"", pos);
		}
	}

	private static function isNear(expected:Array<String>, found:Array<Null<Float>>):Bool
	{
		if (expected.length != found.length) return false;
		for (i in 0...expected.length)
		{
			if (expected[i] == "." || found[i] == null)
			{
				if (expected[i] != "." || found[i] != null) return false;
			}
			else if (!(Math.abs(Std.parseFloat(expected[i]) - found[i]) <= TOLERANCE)) return false;
		}
		return true;
	}

	private static function getLines(spec:String):Array<Array<Null<Float>>>
	{
		var parts = spec.split("|"), props:Array<Array<String>> = [];
		var width = 0.0, defaultSize = 0, wordWrap = false, input = false;
		for (word in parts[0].split(" "))
		{
			switch (word)
			{
				case "":
				case "wrap": wordWrap = true;
				case "input": input = true;
				default:
					var prop = word.split("=");
					if (prop[0] == "default") defaultSize = Std.parseInt(prop[1]);
					else if (prop.length == 1 && word != "bullet") width = Std.parseFloat(word.substr(1));
					else props.push(prop);
			}
		}

		var units:Array<Int> = [], ranges = [];
		for (i in 1...parts.length)
		{
			var colon = parts[i].indexOf(":"), begin = units.length;
			var words = parts[i].substr(0, colon).split(" ");
			units = units.concat(TextUnicode.getUnits(LineCase.getText(parts[i].substr(colon + 1))));
			var format = getFormat(props);
			format.size = Std.parseInt(words[0]);
			if (words.length > 1) format.letterSpacing = Std.parseFloat(words[1].substr(1));
			ranges.push(new TextFormatRange(format, begin, units.length));
		}
		var last = ranges[0].format.clone();
		if (defaultSize > 0) last.size = defaultSize;
		ranges.push(new TextFormatRange(last, units.length, units.length));

		var layout = new TextFieldLayout(units, ranges, width, wordWrap, true, input);
		var result:Array<Array<Null<Float>>> = [[layout.textWidth, layout.textHeight]];
		for (line in layout.lines)
		{
			var values:Array<Null<Float>> = [line.begin, line.length, line.x, line.width, line.ascent, line.descent, line.leading], right:Null<Float> = null;
			for (i in line.begin...line.begin + line.length)
			{
				var bounds = layout.getCharBoundaries(i);
				values.push(bounds == null ? null : bounds.x);
				if (bounds != null) right = bounds.right;
			}
			if (right != null) values.push(right);
			result.push(values);
		}
		return result;
	}

	private static function getFormat(props:Array<Array<String>>):TextFormat
	{
		var format = new TextFormat(TestFonts.SERIF);
		format.letterSpacing = 0;
		for (prop in props)
		{
			switch (prop[0])
			{
				case "align": format.align = prop[1];
				case "blockIndent": format.blockIndent = Std.parseInt(prop[1]);
				case "bullet": format.bullet = true;
				case "indent": format.indent = Std.parseInt(prop[1]);
				case "leading": format.leading = Std.parseInt(prop[1]);
				case "leftMargin": format.leftMargin = Std.parseInt(prop[1]);
				case "letterSpacing": format.letterSpacing = Std.parseFloat(prop[1]);
				case "rightMargin": format.rightMargin = Std.parseInt(prop[1]);
				case "tabStops": format.tabStops = [for (stop in prop[1].split(",")) Std.parseInt(stop)];
				default: throw "no such thing as " + prop[0];
			}
		}
		return format;
	}

	// The cases

	// Each letter has the spacing of its own format, and so do the characters that do not show
	public function test_letterSpacing()
	{
		check([
			"w200|14 l2:ab|14:ab" => "36.8 19; 0 4 2 36.8 14.95 4.05 0 2 11.85 22.4 30.25 38.8",
			"w69|9 l3:=(    _ ab" => "57.9 12.2; 0 10 2 57.9 9.6 2.6 0 2 5 11.1 16.4 21.7 27 32.3 38.05 43.35 51.4 59.9",
			"w70 wrap letterSpacing=2.5|20:ab`=" => "38.65 27.15; 0 4 2 38.65 21.35 5.8 0 2 15.75 30.5 38.15 40.65",
			"w72 letterSpacing=1|20:a*b}c" => "38.3 27.15; 0 5 2 38.3 21.35 5.8 0 2 14.25 15.25 28.5 29.5 40.3"
		]);
	}

	// Only the space and the no-break space go past the end of a line
	public function test_spaces()
	{
		check([
			"w200 align=right|20 l2:a`" => "13.25 27.15; 0 2 184.7 13.25 21.35 5.8 0 184.7 197.95 205.1",
			"w200 align=right|20 l2:a#" => "35.25 27.15; 0 2 162.7 35.25 21.35 5.8 0 162.7 175.95 197.95",
			"w43 wrap|20:ab#ab" => "31.25 81.45; 0 2 2 23.5 21.35 5.8 0 2 13.25 25.5; 2 2 2 31.25 21.35 5.8 0 2 22 33.25; 4 1 2 12.25 21.35 5.8 0 2 14.25",
			"w43 wrap|20:ab`ab" => "28.65 54.3; 0 3 2 28.65 21.35 5.8 0 2 13.25 25.5 30.65; 3 2 2 23.5 21.35 5.8 0 2 13.25 25.5",
			"w60 wrap|20:aa a`b" => "28.65 54.3; 0 3 2 27.65 21.35 5.8 0 2 13.25 24.5 29.65; 3 3 2 28.65 21.35 5.8 0 2 13.25 18.4 30.65",
			"w43 wrap|20:aa=bb" => "34.75 54.3; 0 4 2 34.75 21.35 5.8 0 2 13.25 . 24.5 36.75; 4 1 2 12.25 21.35 5.8 0 2 14.25",
			"w36 wrap input align=right|20:-`    " => "6.15 27.15; 0 6 27.8 6.15 21.35 5.8 0 27.8 33.95 39.1 44.25 49.4 54.55 59.7",
			"w37 wrap leftMargin=16|14:(/ abab`#`" => "20 76; 0 3 18 12.4 14.95 4.05 0 18 22.8 26.8 30.4; 3 2 18 16.4 14.95 4.05 0 18 25.85 34.4; 5 3 18 20 14.95 4.05 0 18 25.85 34.4 38; 8 2 18 17.6 14.95 4.05 0 18 32 35.6",
			"w42 wrap|14:ab `  ab" => "30.8 38; 0 6 2 30.8 14.95 4.05 0 2 9.85 18.4 22 25.6 29.2 32.8; 6 2 2 16.4 14.95 4.05 0 2 9.85 18.4",
			"w80 wrap|14:-   (`ab-`=|13:aa``_#(/=" => "47.8 38; 0 10 2 47.8 14.95 4.05 0 2 6.3 9.9 13.5 17.1 21.9 25.5 33.35 41.9 46.2 49.8; 10 10 2 46.45 14.95 4.05 0 . 2 9.3 16.6 19.95 23.3 27.3 40.3 44.75 . 48.45"
		]);
	}

	// A tab is a part of a word, and does not get narrower at the end of a line
	public function test_tabs()
	{
		check([
			"w31 wrap|14:  ^" => "36 38; 0 2 2 7.2 14.95 4.05 0 2 5.6 9.2; 2 1 2 36 14.95 4.05 0 2 38",
			"w32 wrap|20:ab^aab ~~" => "52.2 135.75; 0 2 2 23.5 21.35 5.8 0 2 13.25 25.5; 2 1 2 52.2 21.35 5.8 0 2 54.2; 3 2 2 22.5 21.35 5.8 0 2 13.25 24.5; 5 3 2 17.4 21.35 5.8 0 2 14.25 . 19.4; 8 1 2 0 21.35 5.8 0 .; 9 0 2 0 21.35 5.8 0",
			"w92 wrap|20:aaa^ ab ^1" => "86 54.3; 0 8 2 86 21.35 5.8 0 2 13.25 24.5 35.75 54.2 59.35 70.6 82.85 88; 8 2 2 63.35 21.35 5.8 0 2 54.2 65.35",
			"w104 wrap bullet|14:^~^^" => "38 57; 0 2 38 38 14.95 4.05 0 38 . 76; 2 1 38 38 14.95 4.05 0 38 76; 3 1 38 38 14.95 4.05 0 38 76",
			"w107 wrap|14:aab^1^1a11~1" => "97.45 57; 0 9 2 97.45 14.95 4.05 0 2 9.85 17.7 26.25 38 45.8 76 83.8 91.65 99.45; 9 2 2 7.8 14.95 4.05 0 2 . 9.8; 11 1 2 7.8 14.95 4.05 0 2 9.8",
			"w56 wrap tabStops=50,90|14:  ^11ab a" => "50 57; 0 2 2 7.2 14.95 4.05 0 2 5.6 9.2; 2 1 2 50 14.95 4.05 0 2 52; 3 6 2 43.45 14.95 4.05 0 2 9.8 17.6 25.45 34 37.6 45.45",
			"w74 wrap bullet tabStops=30|9:^^1" => "5 12.2; 0 3 38 5 9.6 2.6 0 . . 38 43",
			"w44 wrap blockIndent=1 tabStops=50,90|20:^~~~^^~ 1" => "49 162.9; 0 2 3 49 21.35 5.8 0 3 . 52; 2 1 3 0 21.35 5.8 0 .; 3 1 3 0 21.35 5.8 0 .; 4 1 3 49 21.35 5.8 0 3 52; 5 2 3 49 21.35 5.8 0 3 . 52; 7 2 3 16.3 21.35 5.8 0 3 8.15 19.3",
			"w35 wrap indent=18|13:aaa^~~" => "33.2 70.4; 0 1 20 7.3 13.85 3.75 0 20 27.3; 1 2 2 14.6 13.85 3.75 0 2 9.3 16.6; 3 2 2 33.2 13.85 3.75 0 2 . 35.2; 5 1 20 0 13.85 3.75 0 .; 6 0 20 0 13.85 3.75 0"
		]);
	}

	// No line begins before the field or after it
	public function test_margins()
	{
		check([
			"w105 indent=-10|14:- " => "7.9 19; 0 2 2 7.9 14.95 4.05 0 2 6.3 9.9",
			"w106 wrap indent=-7|20:_(   a" => "39.75 27.15; 0 6 2 39.75 21.35 5.8 0 2 8.15 15.05 20.2 25.35 30.5 41.75",
			"w100 leftMargin=5 indent=-3|14:ab" => "16.4 19; 0 2 4 16.4 14.95 4.05 0 4 11.85 20.4",
			"w36 bullet|14:abc~ V ababcab-" => "77 38; 0 4 34 23.25 14.95 4.05 0 34 41.85 50.4 . 57.25; 4 11 34 77 14.95 4.05 0 34 37.6 47.05 50.65 58.5 67.05 74.9 83.45 90.3 98.15 106.7 111",
			"w32 wrap bullet|13:=-ab -_  aab`" => "11.3 158.4; 0 1 30 0 13.85 3.75 0 .; 1 1 30 4 13.85 3.75 0 30 34; 2 1 30 7.3 13.85 3.75 0 30 37.3; 3 2 30 11.3 13.85 3.75 0 30 37.95 41.3; 5 1 30 4 13.85 3.75 0 30 34; 6 3 30 10.7 13.85 3.75 0 30 34 37.35 40.7; 9 1 30 7.3 13.85 3.75 0 30 37.3; 10 1 30 7.3 13.85 3.75 0 30 37.3; 11 2 30 11.3 13.85 3.75 0 30 37.95 41.3",
			"w32 wrap rightMargin=18 bullet|14: 1" => "7.8 38; 0 1 30 3.6 14.95 4.05 0 30 33.6; 1 1 30 7.8 14.95 4.05 0 30 37.8"
		]);
	}

	// The leading counts where there is but one line, and the empty one at the end is in the default format
	public function test_heights()
	{
		check([
			"w39 wrap leading=1|9:`" => "2.3 13.2; 0 1 2 2.3 9.6 2.6 1 2 4.3",
			"w72 leading=-2|9:^1 ^ ~" => "49.1 10.2; 0 6 2 49.1 9.6 2.6 -2 2 24.4 29.4 31.7 48.8 . 51.1; 6 0 2 0 9.6 2.6 -2",
			"w100 wrap leading=4|14:ab~ab" => "16.4 42; 0 3 2 16.4 14.95 4.05 4 2 9.85 . 18.4; 3 2 2 16.4 14.95 4.05 4 2 9.85 18.4",
			"w100 wrap default=30|14:ab~|20:ab~" => "23.5 46.15; 0 3 2 16.4 14.95 4.05 0 2 9.85 . 18.4; 3 3 2 23.5 21.35 5.8 0 2 13.25 . 25.5; 6 0 2 0 32 8.75 0",
			"w100 wrap input default=30|14:ab~|20:~" => "16.4 86.9; 0 3 2 16.4 14.95 4.05 0 2 9.85 . 18.4; 3 1 2 0 21.35 5.8 0 .; 4 0 2 0 32 8.75 0",
			"w100 wrap|14:ab~|20:a~~" => "16.4 73.3; 0 3 2 16.4 14.95 4.05 0 2 9.85 . 18.4; 3 2 2 11.25 21.35 5.8 0 2 . 13.25; 5 1 2 0 21.35 5.8 0 .; 6 0 2 0 14.95 4.05 0",
			"w100 input leading=3|14:" => "0 22; 0 0 2 0 14.95 4.05 3"
		]);
	}

	// The width of a justified line is without the spacing of its last character, and no-break spaces do not grow
	public function test_justified()
	{
		check([
			"w100 wrap align=justify|14:ab ab aba baa ab baba~ab" => "92.1 57; 0 14 2 92.1 14.95 4.05 0 2 9.85 18.4 23.3 31.15 39.7 44.6 52.45 61 68.85 73.75 82.3 90.15 98 101.6; 14 8 2 52.8 14.95 4.05 0 2 9.85 18.4 22 30.55 38.4 46.95 . 54.8; 22 2 2 16.4 14.95 4.05 0 2 9.85 18.4",
			"w100 wrap align=justify|14:ab`ab aba ba`ab baba~ab" => "72.8 57; 0 10 2 64.25 14.95 4.05 0 2 9.85 18.4 22 29.85 38.4 73.75 81.6 90.15 98 101.6; 10 11 2 72.8 14.95 4.05 0 2 10.55 18.4 22 29.85 38.4 42 50.55 58.4 66.95 . 74.8; 21 2 2 16.4 14.95 4.05 0 2 9.85 18.4",
			"w69 wrap align=justify blockIndent=4|20 l3: ~" => "0 27.15; 0 2 6 3 21.35 5.8 0 6 . 14.15; 2 0 6 0 21.35 5.8 0",
			"w81 wrap align=justify letterSpacing=-1|9: ~~a 1~" => "10.35 36.6; 0 2 2 1 9.6 2.6 0 2 . 3.3; 2 1 2 1 9.6 2.6 0 .; 3 4 2 10.35 9.6 2.6 0 2 6.05 7.35 . 11.35; 7 0 2 0 9.6 2.6 0",
			"w73 align=justify rightMargin=3 indent=7|14:/_(a /    a#|20 l3:~abaa" => "61.8 54.3; 0 13 9 61.8 21.35 5.8 0 9 13 17.3 22.1 29.95 33.55 37.55 41.15 44.75 48.35 51.95 59.8 . 73.8; 13 4 9 55 21.35 5.8 0 9 23.25 38.5 52.75 67",
			"w35 align=justify bullet leading=5 letterSpacing=-1|13: " => "1 22.6; 0 1 33 1 13.85 3.75 5 33 35.35"
		]);
	}
}
#end
