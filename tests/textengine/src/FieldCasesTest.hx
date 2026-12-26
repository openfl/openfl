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
	AIR 32 gives for the same file. A `font` is one of the system, and not embedded.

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
					else if (prop.length == 1 && word != "bullet" && word != "bold" && word != "italic") width = Std.parseFloat(word.substr(1));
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

		var layout = new TextFieldLayout(units, ranges, width, wordWrap, spec.indexOf("font=") == -1, input);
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
				case "bold": format.bold = true;
				case "bullet": format.bullet = true;
				case "font": format.font = prop[1].split("+").join(" ");
				case "indent": format.indent = Std.parseInt(prop[1]);
				case "italic": format.italic = true;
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
			"w35 wrap indent=18|13:aaa^~~" => "33.2 70.4; 0 1 20 7.3 13.85 3.75 0 20 27.3; 1 2 2 14.6 13.85 3.75 0 2 9.3 16.6; 3 2 2 33.2 13.85 3.75 0 2 . 35.2; 5 1 20 0 13.85 3.75 0 .; 6 0 20 0 13.85 3.75 0",
			"w40 wrap align=justify indent=2|14:abab^^|20 l3:``// (-a-_ab " => "34 181.9; 0 5 4 34 14.95 4.05 0 4 11.85 20.4 28.25 36.8 38; 5 3 2 33 21.35 5.8 0 2 38 46.15 54.3; 8 3 2 14.5 21.35 5.8 0 2 10.75 19.5 27.65; 11 2 2 16.05 21.35 5.8 0 2 11.9 21.05; 13 2 2 20.4 21.35 5.8 0 2 16.25 25.4; 15 2 2 20.4 21.35 5.8 0 2 11.15 25.4; 17 2 2 12.25 21.35 5.8 0 2 17.25 25.4"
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
			"w35 align=justify bullet leading=5 letterSpacing=-1|13: " => "1 22.6; 0 1 33 1 13.85 3.75 5 33 35.35",
			"w18 wrap align=justify leftMargin=18|20: a" => "11.25 54.3; 0 1 16 0 21.35 5.8 0 16 21.15; 1 1 16 11.25 21.35 5.8 0 16 27.25",
			"w19 wrap align=justify|14 l0: aa^ab a ^^1" => "36 190; 0 1 2 0 14.95 4.05 0 2 5.6; 1 1 2 7.85 14.95 4.05 0 2 9.85; 2 1 2 7.85 14.95 4.05 0 2 9.85; 3 1 2 36 14.95 4.05 0 2 38; 4 1 2 7.85 14.95 4.05 0 2 9.85; 5 2 2 8.55 14.95 4.05 0 2 10.55 14.15; 7 2 2 7.85 14.95 4.05 0 2 9.85 13.45; 9 1 2 36 14.95 4.05 0 2 38; 10 1 2 36 14.95 4.05 0 2 38; 11 1 2 7.8 14.95 4.05 0 2 9.8",
			"w23 wrap align=justify|13: ``_(ab" => "15.75 52.8; 0 3 2 0 13.85 3.75 0 2 5.35 8.7 12.05; 3 3 2 15.75 13.85 3.75 0 2 6 10.45 17.75; 6 1 2 7.95 13.85 3.75 0 2 9.95"
		]);
	}

	// Texts with much of it together, picked out of thousands of random ones
	public function test_mixed()
	{
		check([
			"w36 wrap rightMargin=8 bullet|9: aab^1 ^|13:1  ab a~ab ~  " => "14.8 208.6; 0 1 34 2.3 9.6 2.6 0 34 36.3; 1 1 34 5.05 9.6 2.6 0 34 39.05; 2 1 34 5.05 9.6 2.6 0 34 39.05; 3 1 34 5.5 9.6 2.6 0 34 39.5; 4 1 34 14.8 9.6 2.6 0 34 48.8; 5 2 34 7.3 9.6 2.6 0 34 39 41.3; 7 1 34 14.8 9.6 2.6 0 34 48.8; 8 3 34 13.95 13.85 3.75 0 34 41.25 44.6 47.95; 11 1 34 7.3 13.85 3.75 0 34 41.3; 12 2 34 11.3 13.85 3.75 0 34 41.95 45.3; 14 2 34 7.3 13.85 3.75 0 34 . 41.3; 16 1 34 7.3 13.85 3.75 0 34 41.3; 17 3 34 11.3 13.85 3.75 0 34 41.95 . 45.3; 20 2 34 6.7 13.85 3.75 0 34 37.35 40.7",
			"w83 wrap align=center|13: ababc-ababaab   |13:^ 1|14:~^^~^a" => "74 92.2; 0 7 19.4 44.2 13.85 3.75 0 19.4 22.75 30.05 38 45.3 53.25 59.6 63.6; 7 12 7.3 68.4 13.85 3.75 0 7.3 14.6 22.55 29.85 37.8 45.1 52.4 60.35 63.7 67.05 70.4 75.7 79.05; 19 2 37.85 7.25 14.95 4.05 0 37.85 . 45.1; 21 3 4.5 74 14.95 4.05 0 4.5 40.5 . 78.5; 24 2 19.55 43.85 14.95 4.05 0 19.55 55.55 63.4",
			"w91 wrap align=justify|9: ( / =``|14:ab__(-" => "51.25 19; 0 14 2 51.25 14.95 4.05 0 2 4.3 7.4 9.7 12.25 . 14.55 16.85 19.15 27 35.55 39.85 44.15 48.95 53.25",
			"w81 wrap align=justify leftMargin=5|14:_ a    abaab`(" => "49.05 38; 0 7 7 15.75 14.95 4.05 0 7 11.3 71.15 79 82.6 86.2 89.8 93.4; 7 7 7 49.05 14.95 4.05 0 7 14.85 23.4 31.25 39.1 47.65 51.25 56.05",
			"w31 wrap align=center rightMargin=4 bullet leading=3|14: aVabV  |14 l1:`   " => "9.45 129; 0 1 29 0 14.95 4.05 3 29 32.6; 1 1 29 7.85 14.95 4.05 3 29 36.85; 2 1 29 9.45 14.95 4.05 3 29 38.45; 3 1 29 7.85 14.95 4.05 3 29 36.85; 4 1 29 8.55 14.95 4.05 3 29 37.55; 5 7 29 9.45 14.95 4.05 3 29 38.45 42.05 45.65 50.25 54.85 59.45 64.05",
			"w31 wrap|14:  -~-a-a -V|9:=  _" => "27.9 57; 0 4 2 11.5 14.95 4.05 0 2 5.6 9.2 . 13.5; 4 5 2 27.9 14.95 4.05 0 2 6.3 14.15 18.45 26.3 29.9; 9 6 2 21.1 14.95 4.05 0 2 6.3 . 15.75 18.05 20.35 23.1"
		]);
	}

	// Words that reach just to the edge, missing characters and empty lines
	public function test_edges()
	{
		check([
			"w100|14:a\uE000b" => "16.4 19; 0 3 2 16.4 14.95 4.05 0 2 . 9.85 18.4",
			"w100 letterSpacing=3|14:a\uE000b" => "22.4 19; 0 3 2 22.4 14.95 4.05 0 2 . 12.85 24.4",
			"w60 wrap|14:ab`ab`ab" => "47.85 38; 0 7 2 47.85 14.95 4.05 0 2 9.85 18.4 22 29.85 38.4 42 49.85; 7 1 2 8.55 14.95 4.05 0 2 10.55",
			"w60 wrap|14:ab\u3000ab\u3000ab" => "49.2 19; 0 8 2 49.2 14.95 4.05 0 2 9.85 . 18.4 26.25 . 34.8 42.65 51.2",
			"w40 wrap|14:ab``ab" => "31.45 38; 0 5 2 31.45 14.95 4.05 0 2 9.85 18.4 22 25.6 33.45; 5 1 2 8.55 14.95 4.05 0 2 10.55",
			"w40 wrap|14:ab\u3000\u3000ab" => "32.8 19; 0 6 2 32.8 14.95 4.05 0 2 9.85 . . 18.4 26.25 34.8",
			"w40 wrap|14:ab\u2003\u2003ab" => "30.4 38; 0 3 2 30.4 14.95 4.05 0 2 9.85 18.4 32.4; 3 3 2 30.4 14.95 4.05 0 2 16 23.85 32.4",
			"w100 bold|14:AVab" => "35.7 19; 0 4 2 35.7 14.95 4.05 0 2 11.85 21.3 29.15 37.7",
			"w100 italic|14:AVab" => "35.7 19; 0 4 2 35.7 14.95 4.05 0 2 11.85 21.3 29.15 37.7",
			"w100 tabStops=30,60|14:a^b^c^d" => "75.4 19; 0 7 2 75.4 14.95 4.05 0 2 9.85 32 40.55 62 . 68.85 77.4",
			"w41 wrap|14:a^b^c^d" => "36 76; 0 2 2 36 14.95 4.05 0 2 9.85 38; 2 2 2 36 14.95 4.05 0 2 10.55 38; 4 2 2 36 14.95 4.05 0 2 8.85 38; 6 1 2 8.55 14.95 4.05 0 2 10.55",
			"w100|14:" => "0 0; 0 0 2 0 14.95 4.05 0",
			"w100 leading=4|14:~" => "0 23; 0 1 2 0 14.95 4.05 4 .; 1 0 2 0 14.95 4.05 4",
			"w20 wrap align=right|14:abcdef" => "16 76; 0 1 10.1 7.85 14.95 4.05 0 10.1 17.95; 1 2 2.55 15.4 14.95 4.05 0 2.55 11.1 17.95; 3 2 2 16 14.95 4.05 0 2 10.55 18; 5 1 12.8 5.15 14.95 4.05 0 12.8 17.95",
			"w4 wrap|14:ab" => "8.55 38; 0 1 2 7.85 14.95 4.05 0 2 9.85; 1 1 2 8.55 14.95 4.05 0 2 10.55",
			"w100|14:a~|20:b" => "12.25 46.15; 0 2 2 7.85 14.95 4.05 0 2 . 9.85; 2 1 2 12.25 21.35 5.8 0 2 14.25",
			"w100|14:a|20:~|14:b" => "8.55 46.15; 0 2 2 7.85 21.35 5.8 0 2 . 9.85; 2 1 2 8.55 14.95 4.05 0 2 10.55",
			"w100|14:ab|20:ab|14:~ab" => "39.9 46.15; 0 5 2 39.9 21.35 5.8 0 2 9.85 18.4 29.65 . 41.9; 5 2 2 16.4 14.95 4.05 0 2 9.85 18.4",
			"w100|14:<ab>" => "16.4 19; 0 4 2 16.4 14.95 4.05 0 . 2 9.85 . 18.4",
			"w102.95 wrap|14:and runs away" => "63.3 38; 0 9 2 63.3 14.95 4.05 0 2 9.85 18.85 27.4 31 37.55 46.4 55.4 61.7 65.3; 9 4 2 35.65 14.95 4.05 0 2 9.85 21.9 29.75 37.65",
			"w102.95 wrap|14:and runs away~a" => "63.3 57; 0 9 2 63.3 14.95 4.05 0 2 9.85 18.85 27.4 31 37.55 46.4 55.4 61.7 65.3; 9 5 2 35.65 14.95 4.05 0 2 9.85 21.9 29.75 . 37.65; 14 1 2 7.85 14.95 4.05 0 2 9.85",
			"w102.9 wrap|14:and runs away" => "63.3 38; 0 9 2 63.3 14.95 4.05 0 2 9.85 18.85 27.4 31 37.55 46.4 55.4 61.7 65.3; 9 4 2 35.65 14.95 4.05 0 2 9.85 21.9 29.75 37.65",
			"w103 wrap|14:and runs away" => "98.95 19; 0 13 2 98.95 14.95 4.05 0 2 9.85 18.85 27.4 31 37.55 46.4 55.4 61.7 65.3 73.15 85.2 93.05 100.95",
			"w102.95 wrap|14:and" => "25.4 19; 0 3 2 25.4 14.95 4.05 0 2 9.85 18.85 27.4",
			"w60 wrap align=justify|14 l-10:aa aa aa aa|60:m" => "20.25 81.55; 0 12 2 20.25 64.05 17.5 0 2 -0.15 -2.3 -8.7 -10.85 -13 -19.4 -21.55 -23.7 -30.1 -32.25 -34.4 22.25",
			"w70 wrap align=justify|14:aaaaaaaaaaaaaaaa" => "62.8 38; 0 8 2 62.8 14.95 4.05 0 2 9.85 17.7 25.55 33.4 41.25 49.1 56.95 64.8; 8 8 2 62.8 14.95 4.05 0 2 9.85 17.7 25.55 33.4 41.25 49.1 56.95 64.8",
			"w100|0:ab" => "1.15 1.3; 0 2 2 1.15 1.05 0.25 0 2 2.55 3.15",
			"w100|0:ab|14:c" => "8 19; 0 3 2 8 14.95 4.05 0 2 2.55 3.15 10",
			"w68 align=center indent=11|14:~~~" => "0 57; 0 1 39.5 0 14.95 4.05 0 .; 1 1 39.5 0 14.95 4.05 0 .; 2 1 39.5 0 14.95 4.05 0 .; 3 0 39.5 0 14.95 4.05 0",
			"w106 wrap align=right indent=16|9:~1~" => "5 24.4; 0 1 103.95 0 9.6 2.6 0 .; 1 2 98.95 5 9.6 2.6 0 98.95 . 103.95; 3 0 103.95 0 9.6 2.6 0",
			"w34 wrap align=right indent=19|20 l1:ab  (" => "13.25 81.45; 0 1 21 12.25 21.35 5.8 0 21 33.25; 1 3 18.7 13.25 21.35 5.8 0 18.7 31.95 38.1 44.25; 4 1 24.05 7.9 21.35 5.8 0 24.05 31.95"
		]);
	}

	// A mark has no room of its own but for the spacing of a letter, and none goes with a tab or a line end
	public function test_marks()
	{
		check([
			"w200|13:a^\u0301b" => "41.15 17.6; 0 4 2 41.15 13.85 3.75 0 2 9.3 . 35.2 43.15",
			"w200|13:a\u0301^b" => "41.15 17.6; 0 4 2 41.15 13.85 3.75 0 2 . 9.3 35.2 43.15",
			"w200|13:a~\u0301b" => "7.95 35.2; 0 2 2 7.3 13.85 3.75 0 2 . 9.3; 2 2 2 7.95 13.85 3.75 0 . 2 9.95",
			"w200|13:a~~\u0301b" => "7.95 52.8; 0 2 2 7.3 13.85 3.75 0 2 . 9.3; 2 1 2 0 13.85 3.75 0 .; 3 2 2 7.95 13.85 3.75 0 . 2 9.95",
			"w200|20:a\u0301b" => "23.5 27.15; 0 3 2 23.5 21.35 5.8 0 2 . 13.25 25.5",
			"w200|20:a\u0301\u0302b" => "23.5 27.15; 0 4 2 23.5 21.35 5.8 0 2 . . 13.25 25.5",
			"w200|20:x\u0301b" => "23.8 27.15; 0 3 2 23.8 21.35 5.8 0 2 . 13.55 25.8",
			"w200|20:\u0301b" => "12.25 27.15; 0 2 2 12.25 21.35 5.8 0 . 2 14.25",
			"w200|20:f\u0301i" => "13.7 27.15; 0 3 2 13.7 21.35 5.8 0 2 . 9.35 15.7",
			"w200|20:a b\u0301 c" => "43.6 27.15; 0 6 2 43.6 21.35 5.8 0 2 13.25 18.4 . 30.65 35.8 45.6",
			"w200|20:a \u0301b" => "28.65 27.15; 0 4 2 28.65 21.35 5.8 0 2 13.25 . 18.4 30.65",
			"w200 letterSpacing=3|20:a\u0301b" => "32.5 27.15; 0 3 2 32.5 21.35 5.8 0 2 16.25 19.25 34.5",
			"w100 align=justify wrap|20:a\u0301 b\u0301 c\u0301 d e\u0301 f" => "89.3 27.15; 0 15 2 89.3 21.35 5.8 0 2 . 13.25 18.4 . 30.65 35.8 . 45.6 50.75 63 68.15 . 78.8 83.95 91.3",
			"w14 wrap|20:a\u0301a\u0301a\u0301" => "11.25 162.9; 0 1 2 11.25 21.35 5.8 0 2 13.25; 1 1 2 0 21.35 5.8 0 .; 2 1 2 11.25 21.35 5.8 0 2 13.25; 3 1 2 0 21.35 5.8 0 .; 4 1 2 11.25 21.35 5.8 0 2 13.25; 5 1 2 0 21.35 5.8 0 ."
		]);
	}

	// The least size is 1
	public function test_small()
	{
		check([
			"w100|1:a^b" => "1.2 1.3; 0 3 2 1.2 1.05 0.25 0 2 2.55 2.6 3.2",
			"w100|0:Wa^b" => "3.8 1.3; 0 4 2 3.8 1.05 0.25 0 2 3 3.55 5.2 5.8",
			"w100|0.4:Wa" => "1.55 1.3; 0 2 2 1.55 1.05 0.25 0 2 3 3.55",
			"w60.9 align=right|13:ab" => "15.25 17.6; 0 2 43.6 15.25 13.85 3.75 0 43.6 50.9 58.85",
			"w60.5 wrap leftMargin=20 rightMargin=10 align=right|13:ab cd" => "15.25 35.2; 0 3 33.2 15.25 13.85 3.75 0 33.2 40.5 48.45 51.8; 3 2 34.15 14.3 13.85 3.75 0 34.15 40.5 48.45"
		]);
	}

	// With the fonts of Windows lines and letters are of whole pixels
	public function test_deviceLines()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		check([
			"w200 font=Arial|12:AVfi Ta. Wo" => "61 15; 0 11 2 61 12 3 0 2 9 16 19 22 25 32 39 42 45 56 63",
			"w60 wrap font=Arial|12:AVfi Ta. Wo ab cd" => "51 30; 0 9 2 43 12 3 0 2 9 16 19 22 25 32 39 42 45; 9 8 2 51 12 3 0 2 13 20 23 30 37 40 46 53",
			"w75 wrap align=center font=Arial|13:ab AV cde fgh ij" => "61 32; 0 10 7 61 13 3 0 7 14 21 25 34 43 47 54 61 68 72; 10 6 24 27 13 3 0 24 27 34 41 45 48 51",
			"w75 wrap align=right font=Arial|13:ab AV cde fgh ij" => "61 32; 0 10 11 61 13 3 0 11 18 25 29 38 47 51 58 65 72 76; 10 6 45 27 13 3 0 45 48 55 62 66 69 72",
			"w75 wrap align=justify font=Arial|13:ab AV cde fgh ij" => "61 32; 0 10 2 61 13 3 0 2 9 16 25 34 43 52 59 66 73 77; 10 6 2 27 13 3 0 2 5 12 19 23 26 29",
			"w50 align=center font=Arial|13:ab" => "14 16; 0 2 18 14 13 3 0 18 25 32",
			"w51 align=center font=Arial|13:ab" => "14 16; 0 2 18 14 13 3 0 18 25 32",
			"w50.5 align=right font=Arial|13:ab" => "14 16; 0 2 33 14 13 3 0 33 40 47",
			"w150 font=Arial|16:a^b^c" => "62 18; 0 5 2 62 15 3 0 2 11 28 37 56 64",
			"w150 font=Times+New+Roman|16:AVab^c" => "53 19; 0 6 2 53 15 4 0 2 13 24 31 39 48 55",
			"w150 font=Courier+New|11:ab^c d" => "47 14; 0 6 2 47 11 3 0 2 9 16 28 35 42 49",
			"w150 font=Verdana|11:ab^c d" => "39 13; 0 6 2 39 11 2 0 2 9 16 24 30 34 41",
			"w150 font=Georgia|15:ab^c d" => "45 18; 0 6 2 45 15 3 0 2 10 18 28 35 39 47",
			"w150 font=Arial bold|12:AVab^c" => "53 15; 0 6 2 53 12 3 0 2 10 18 25 32 48 55",
			"w150 font=Arial italic|12:AVab^c" => "44 15; 0 6 2 44 12 3 0 2 10 18 25 33 40 46",
			"w150 font=Arial bold italic|12:AVab^c" => "53 15; 0 6 2 53 12 3 0 2 11 20 27 34 48 55",
			"w150 font=Times+New+Roman bold|17:AVab^c" => "62 19; 0 6 2 62 15 4 0 2 13 24 32 41 56 64",
			"w150 font=Arial|12 l1.5:ab cd" => "40 15; 0 5 2 40 12 3 0 2 11 20 25 33 42",
			"w150 font=Arial|12 l1.4:ab cd" => "35 15; 0 5 2 35 12 3 0 2 10 18 22 29 37",
			"w150 font=Arial|12 l-1:ab cd" => "25 15; 0 5 2 25 12 3 0 2 8 14 16 21 27",
			"w200 font=Arial|8:ab|24:ab|9:ab" => "45 27; 0 6 2 45 21 6 0 2 6 10 23 37 42 47",
			"w200 font=Arial|72:AVa" => "136 81; 0 3 2 136 65 16 0 2 50 98 138",
			"w200 font=Arial|19:ab|23:cd|27:ef" => "67 32; 0 6 2 67 26 6 0 2 12 23 35 47 62 69",
			"w200 font=Arial|100:a" => "56 112; 0 1 2 56 90 22 0 2 58",
			"w200 font=Arial|250:a" => "139 278; 0 1 2 139 224 54 0 2 141",
			"w100 font=Arial leading=3 bullet|12:ab~ab" => "14 33; 0 3 38 14 12 3 3 38 45 . 52; 3 2 38 14 12 3 3 38 45 52",
			"w100 font=Arial tabStops=30,60|12:a^b^c^d" => "73 15; 0 7 2 73 12 3 0 2 9 32 39 62 . 68 75",
			"w100.7 wrap font=Arial leftMargin=5 indent=8|12:ab ab ab ab ab ab ab ab ab" => "85 30; 0 15 15 85 12 3 0 15 22 29 32 39 46 49 56 63 66 73 80 83 90 97 100; 15 11 7 65 12 3 0 7 14 21 24 31 38 41 48 55 58 65 72",
			"w150 font=Arial|14:a_b" => "21 16; 0 3 2 21 13 3 0 2 10 15 23",
			"w100 font=Arial|12:" => "0 0; 0 0 2 0 12 3 0",
			"w100 input font=Arial|12:" => "0 15; 0 0 2 0 12 3 0",
			"w100 font=Arial|12:a~" => "7 15; 0 2 2 7 12 3 0 2 . 9; 2 0 2 0 12 3 0"
		]);
	}

	// Every letter has the width that Windows gives it at its size
	public function test_deviceLetters()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		check([
			"w2000 font=Arial|8:abcdefghijklmnopqrstuvwxyz" => "94 10; 0 26 2 94 8 2 0 2 6 10 14 18 22 24 29 33 35 37 40 42 48 52 56 60 65 68 72 74 78 81 86 89 92 96",
			"w2000 font=Arial|8:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "138 10; 0 26 2 138 8 2 0 2 7 12 18 24 29 34 40 46 48 52 57 61 68 74 80 85 91 97 102 107 113 118 125 130 135 140",
			"w2000 font=Arial|8:0123456789.,;:!?-+()'" => "71 10; 0 21 2 71 8 2 0 2 6 10 14 18 22 26 30 34 38 42 44 46 48 50 53 57 60 65 68 71 73",
			"w2000 font=Arial|11:abcdefghijklmnopqrstuvwxyz" => "142 14; 0 26 2 142 11 3 0 2 8 14 20 26 32 36 42 48 50 52 57 59 67 73 79 85 91 95 101 104 110 116 126 132 138 144",
			"w2000 font=Arial|11:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "180 14; 0 26 2 180 11 3 0 2 10 17 24 31 37 43 51 58 60 65 72 78 86 93 101 107 115 122 129 135 142 150 160 167 175 182",
			"w2000 font=Arial|11:0123456789.,;:!?-+()'" => "100 14; 0 21 2 100 11 3 0 2 8 14 20 26 32 38 44 50 56 62 65 68 71 74 76 82 86 92 96 100 102",
			"w2000 font=Arial|12:abcdefghijklmnopqrstuvwxyz" => "155 15; 0 26 2 155 12 3 0 2 9 16 22 29 36 39 46 53 56 59 65 68 79 86 93 100 107 111 118 121 128 133 142 147 152 157",
			"w2000 font=Arial|12:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "206 15; 0 26 2 206 12 3 0 2 9 17 26 35 43 50 59 68 71 77 85 92 101 110 119 127 136 145 153 160 169 176 187 194 201 208",
			"w2000 font=Arial|12:0123456789.,;:!?-+()'" => "113 15; 0 21 2 113 12 3 0 2 9 16 23 30 37 44 51 58 65 72 75 78 81 84 87 94 98 105 109 113 115",
			"w2000 font=Arial|13:abcdefghijklmnopqrstuvwxyz" => "164 16; 0 26 2 164 13 3 0 2 9 16 23 30 37 40 47 54 57 60 67 70 81 88 95 102 109 113 120 124 131 136 145 152 159 166",
			"w2000 font=Arial|13:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "225 16; 0 26 2 225 13 3 0 2 11 20 29 38 47 55 65 74 77 83 92 99 110 119 129 138 148 157 166 173 182 191 204 211 220 227",
			"w2000 font=Arial|13:0123456789.,;:!?-+()'" => "118 16; 0 21 2 118 13 3 0 2 9 16 23 30 37 44 51 58 65 72 76 80 84 88 91 98 102 110 114 118 120",
			"w2000 font=Arial|16:abcdefghijklmnopqrstuvwxyz" => "195 18; 0 26 2 195 15 3 0 2 11 20 28 37 46 50 59 67 71 74 82 85 98 106 115 124 133 138 146 150 158 165 176 183 190 197",
			"w2000 font=Arial|16:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "277 18; 0 26 2 277 15 3 0 2 13 24 36 48 59 69 81 92 95 103 114 123 136 147 159 170 182 193 204 213 224 235 250 261 270 279",
			"w2000 font=Arial|16:0123456789.,;:!?-+()'" => "147 18; 0 21 2 147 15 3 0 2 11 20 29 38 47 56 65 74 83 92 96 100 104 108 113 122 127 136 141 146 149",
			"w2000 font=Arial|24:abcdefghijklmnopqrstuvwxyz" => "309 27; 0 26 2 309 21 6 0 2 15 29 41 55 68 75 89 103 108 114 126 132 152 166 179 193 207 215 227 234 248 259 276 287 299 311",
			"w2000 font=Arial|24:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "417 27; 0 26 2 417 21 6 0 2 17 33 50 67 83 98 117 134 140 152 168 181 200 217 236 252 271 288 304 318 335 350 373 388 404 419",
			"w2000 font=Arial|24:0123456789.,;:!?-+()'" => "222 27; 0 21 2 222 21 6 0 2 15 28 41 54 67 80 93 106 119 132 139 146 153 160 168 181 189 203 211 219 224",
			"w2000 font=Times+New+Roman|8:abcdefghijklmnopqrstuvwxyz" => "98 10; 0 26 2 98 8 2 0 2 6 10 14 18 22 25 29 33 35 38 41 43 50 54 58 62 66 69 72 74 78 82 88 92 97 100",
			"w2000 font=Times+New+Roman|8:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "141 10; 0 26 2 141 8 2 0 2 8 13 18 24 29 33 39 45 48 51 57 62 69 75 81 86 92 97 101 106 112 118 126 132 138 143",
			"w2000 font=Times+New+Roman|8:0123456789.,;:!?-+()'" => "70 10; 0 21 2 70 8 2 0 2 6 10 14 18 22 26 30 34 38 42 44 46 48 50 53 56 59 64 67 70 72",
			"w2000 font=Times+New+Roman|11:abcdefghijklmnopqrstuvwxyz" => "134 14; 0 26 2 134 11 3 0 2 7 12 17 22 27 31 36 42 45 48 54 57 66 72 78 84 89 93 97 101 106 112 119 125 131 136",
			"w2000 font=Times+New+Roman|11:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "191 14; 0 26 2 191 11 3 0 2 10 17 24 32 39 45 52 60 64 68 76 83 93 101 109 116 124 131 136 144 152 159 170 178 186 193",
			"w2000 font=Times+New+Roman|11:0123456789.,;:!?-+()'" => "101 14; 0 21 2 101 11 3 0 2 8 14 20 26 32 38 44 50 56 62 65 68 71 74 78 83 87 93 97 101 103",
			"w2000 font=Times+New+Roman|12:abcdefghijklmnopqrstuvwxyz" => "143 15; 0 26 2 143 12 3 0 2 7 13 18 24 29 33 38 44 47 50 56 59 68 74 80 87 93 97 102 106 112 118 127 132 139 145",
			"w2000 font=Times+New+Roman|12:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "212 15; 0 26 2 212 12 3 0 2 11 19 27 36 43 50 59 68 72 77 86 93 105 114 123 130 139 147 153 161 170 178 189 198 206 214",
			"w2000 font=Times+New+Roman|12:0123456789.,;:!?-+()'" => "102 15; 0 21 2 102 12 3 0 2 8 14 20 26 32 38 44 50 56 62 65 68 71 74 78 83 87 94 98 102 104",
			"w2000 font=Times+New+Roman|13:abcdefghijklmnopqrstuvwxyz" => "156 15; 0 26 2 156 12 3 0 2 8 15 21 28 34 38 45 52 55 58 64 67 76 83 90 97 104 108 114 118 125 132 141 146 153 158",
			"w2000 font=Times+New+Roman|13:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "215 15; 0 26 2 215 12 3 0 2 12 20 28 37 44 51 59 68 72 77 86 93 105 114 123 130 139 147 154 162 171 179 192 201 209 217",
			"w2000 font=Times+New+Roman|13:0123456789.,;:!?-+()'" => "104 15; 0 21 2 104 12 3 0 2 8 14 20 26 32 38 44 50 56 62 65 68 72 75 79 85 89 96 100 104 106",
			"w2000 font=Times+New+Roman|16:abcdefghijklmnopqrstuvwxyz" => "175 19; 0 26 2 175 15 4 0 2 9 17 24 32 39 43 50 57 60 64 72 75 86 93 101 109 117 122 128 132 139 146 157 164 171 177",
			"w2000 font=Times+New+Roman|16:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "270 19; 0 26 2 270 15 4 0 2 13 23 34 45 54 63 74 85 90 96 108 117 131 143 155 164 176 186 195 204 215 226 241 252 263 272",
			"w2000 font=Times+New+Roman|16:0123456789.,;:!?-+()'" => "135 19; 0 21 2 135 15 4 0 2 10 18 26 34 42 50 58 66 74 82 86 90 94 97 102 109 115 124 129 134 137",
			"w2000 font=Times+New+Roman|24:abcdefghijklmnopqrstuvwxyz" => "283 27; 0 26 2 283 21 6 0 2 13 25 36 48 59 67 78 90 96 102 114 120 138 150 162 174 186 194 203 210 222 234 251 263 275 285",
			"w2000 font=Times+New+Roman|24:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "408 27; 0 26 2 408 21 6 0 2 19 35 51 68 83 96 113 130 138 147 164 179 200 217 234 248 265 281 293 307 323 339 362 379 396 410",
			"w2000 font=Times+New+Roman|24:0123456789.,;:!?-+()'" => "205 27; 0 21 2 205 21 6 0 2 14 26 38 50 62 74 86 98 110 122 128 134 141 147 155 165 173 187 195 203 207",
			"w2000 font=Courier+New|8:abcdefghijklmnopqrstuvwxyz" => "130 8; 0 26 2 130 6 2 0 2 7 12 17 22 27 32 37 42 47 52 57 62 67 72 77 82 87 92 97 102 107 112 117 122 127 132",
			"w2000 font=Courier+New|8:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "130 8; 0 26 2 130 6 2 0 2 7 12 17 22 27 32 37 42 47 52 57 62 67 72 77 82 87 92 97 102 107 112 117 122 127 132",
			"w2000 font=Courier+New|8:0123456789.,;:!?-+()'" => "105 8; 0 21 2 105 6 2 0 2 7 12 17 22 27 32 37 42 47 52 57 62 67 72 77 82 87 92 97 102 107",
			"w2000 font=Courier+New|11:abcdefghijklmnopqrstuvwxyz" => "182 14; 0 26 2 182 11 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149 156 163 170 177 184",
			"w2000 font=Courier+New|11:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "182 14; 0 26 2 182 11 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149 156 163 170 177 184",
			"w2000 font=Courier+New|11:0123456789.,;:!?-+()'" => "147 14; 0 21 2 147 11 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149",
			"w2000 font=Courier+New|12:abcdefghijklmnopqrstuvwxyz" => "182 15; 0 26 2 182 12 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149 156 163 170 177 184",
			"w2000 font=Courier+New|12:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "182 15; 0 26 2 182 12 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149 156 163 170 177 184",
			"w2000 font=Courier+New|12:0123456789.,;:!?-+()'" => "147 15; 0 21 2 147 12 3 0 2 9 16 23 30 37 44 51 58 65 72 79 86 93 100 107 114 121 128 135 142 149",
			"w2000 font=Courier+New|13:abcdefghijklmnopqrstuvwxyz" => "208 16; 0 26 2 208 12 4 0 2 10 18 26 34 42 50 58 66 74 82 90 98 106 114 122 130 138 146 154 162 170 178 186 194 202 210",
			"w2000 font=Courier+New|13:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "208 16; 0 26 2 208 12 4 0 2 10 18 26 34 42 50 58 66 74 82 90 98 106 114 122 130 138 146 154 162 170 178 186 194 202 210",
			"w2000 font=Courier+New|13:0123456789.,;:!?-+()'" => "168 16; 0 21 2 168 12 4 0 2 10 18 26 34 42 50 58 66 74 82 90 98 106 114 122 130 138 146 154 162 170",
			"w2000 font=Courier+New|16:abcdefghijklmnopqrstuvwxyz" => "260 18; 0 26 2 260 14 4 0 2 12 22 32 42 52 62 72 82 92 102 112 122 132 142 152 162 172 182 192 202 212 222 232 242 252 262",
			"w2000 font=Courier+New|16:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "260 18; 0 26 2 260 14 4 0 2 12 22 32 42 52 62 72 82 92 102 112 122 132 142 152 162 172 182 192 202 212 222 232 242 252 262",
			"w2000 font=Courier+New|16:0123456789.,;:!?-+()'" => "210 18; 0 21 2 210 14 4 0 2 12 22 32 42 52 62 72 82 92 102 112 122 132 142 152 162 172 182 192 202 212",
			"w2000 font=Courier+New|24:abcdefghijklmnopqrstuvwxyz" => "364 27; 0 26 2 364 20 7 0 2 16 30 44 58 72 86 100 114 128 142 156 170 184 198 212 226 240 254 268 282 296 310 324 338 352 366",
			"w2000 font=Courier+New|24:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "364 27; 0 26 2 364 20 7 0 2 16 30 44 58 72 86 100 114 128 142 156 170 184 198 212 226 240 254 268 282 296 310 324 338 352 366",
			"w2000 font=Courier+New|24:0123456789.,;:!?-+()'" => "294 27; 0 21 2 294 20 7 0 2 16 30 44 58 72 86 100 114 128 142 156 170 184 198 212 226 240 254 268 282 296",
			"w2000 font=Arial bold|8:abcdefghijklmnopqrstuvwxyz" => "109 10; 0 26 2 109 8 2 0 2 6 11 15 20 24 27 32 37 39 42 46 48 55 60 65 70 75 78 82 85 90 95 100 104 107 111",
			"w2000 font=Times+New+Roman italic|8:abcdefghijklmnopqrstuvwxyz" => "94 9; 0 26 2 94 7 2 0 2 6 10 14 18 22 24 28 32 34 36 40 42 48 52 56 60 64 67 70 72 76 80 85 89 93 96",
			"w2000 font=Arial bold|8:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "143 10; 0 26 2 143 8 2 0 2 7 13 19 25 30 35 41 47 49 53 59 64 71 77 83 88 94 100 105 110 116 121 130 135 140 145",
			"w2000 font=Times+New+Roman italic|8:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "132 9; 0 26 2 132 7 2 0 2 7 12 17 23 28 33 39 45 48 52 57 61 68 73 79 84 90 95 99 103 109 114 121 126 130 134",
			"w2000 font=Arial bold|12:abcdefghijklmnopqrstuvwxyz" => "166 15; 0 26 2 166 12 3 0 2 9 16 23 30 37 41 48 55 58 61 68 71 82 89 96 103 110 115 122 126 133 139 149 156 162 168",
			"w2000 font=Times+New+Roman italic|12:abcdefghijklmnopqrstuvwxyz" => "139 15; 0 26 2 139 12 3 0 2 8 14 19 25 30 33 39 45 48 51 57 60 69 75 81 87 93 98 103 106 112 118 126 131 136 141",
			"w2000 font=Arial bold|12:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "203 15; 0 26 2 203 12 3 0 2 10 18 26 34 41 47 55 63 66 73 81 88 98 106 115 123 132 140 148 155 163 171 183 191 198 205",
			"w2000 font=Times+New+Roman italic|12:ABCDEFGHIJKLMNOPQRSTUVWXYZ" => "196 15; 0 26 2 196 12 3 0 2 9 16 24 33 40 47 56 65 69 74 82 89 99 107 116 123 132 139 145 152 161 168 178 185 191 198"
		]);
	}

	// With the fonts of Windows a field is a whole number of pixels wide, the even one where two are as near
	public function test_deviceWidths()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		check([
			"w60.5 wrap align=right font=Arial|13:ab cd ef gh" => "46 32; 0 9 11 46 13 3 0 11 18 25 29 36 43 47 54 57 61; 9 2 43 14 13 3 0 43 50 57",
			"w60.55 wrap align=right font=Arial|13:ab cd ef gh" => "46 32; 0 9 12 46 13 3 0 12 19 26 30 37 44 48 55 58 62; 9 2 44 14 13 3 0 44 51 58",
			"w61.45 wrap align=right font=Arial|13:ab cd ef gh" => "46 32; 0 9 12 46 13 3 0 12 19 26 30 37 44 48 55 58 62; 9 2 44 14 13 3 0 44 51 58",
			"w61.5 wrap align=right font=Arial|13:ab cd ef gh" => "46 32; 0 9 13 46 13 3 0 13 20 27 31 38 45 49 56 59 63; 9 2 45 14 13 3 0 45 52 59",
			"w60.5 wrap align=center font=Arial|13:ab cd ef gh" => "46 32; 0 9 7 46 13 3 0 7 14 21 25 32 39 43 50 53 57; 9 2 23 14 13 3 0 23 30 37",
			"w61.5 wrap align=center font=Arial|13:ab cd ef gh" => "46 32; 0 9 8 46 13 3 0 8 15 22 26 33 40 44 51 54 58; 9 2 24 14 13 3 0 24 31 38",
			"w60.5 wrap align=justify font=Arial|13:ab cd ef gh" => "46 32; 0 9 2 46 13 3 0 2 9 16 25 32 39 48 55 58 62; 9 2 2 14 13 3 0 2 9 16",
			"w60.55 wrap align=justify font=Arial|13:ab cd ef gh" => "46 32; 0 9 2 46 13 3 0 2 9 16 25 32 39 49 56 59 63; 9 2 2 14 13 3 0 2 9 16",
			"w61.5 wrap align=justify font=Arial|13:ab cd ef gh" => "46 32; 0 9 2 46 13 3 0 2 9 16 26 33 40 50 57 60 64; 9 2 2 14 13 3 0 2 9 16",
			"w49.45 wrap font=Arial|13:ab cd ef gh" => "36 32; 0 6 2 36 13 3 0 2 9 16 20 27 34 38; 6 5 2 28 13 3 0 2 9 12 16 23 30",
			"w49.5 wrap font=Arial|13:ab cd ef gh" => "50 32; 0 9 2 50 13 3 0 2 9 16 20 27 34 38 45 48 52; 9 2 2 14 13 3 0 2 9 16",
			"w49.55 wrap font=Arial|13:ab cd ef gh" => "50 32; 0 9 2 50 13 3 0 2 9 16 20 27 34 38 45 48 52; 9 2 2 14 13 3 0 2 9 16",
			"w60.9 wrap font=Arial indent=100|13:ab cd" => "25 32; 0 1 59 7 13 3 0 59 66; 1 4 2 25 13 3 0 2 9 13 20 27",
			"w60.9 wrap font=Arial leftMargin=100|13:ab cd" => "11 64; 0 1 59 7 13 3 0 59 66; 1 2 59 11 13 3 0 59 66 70; 3 1 59 7 13 3 0 59 66; 4 1 59 7 13 3 0 59 66",
			"w60.9 wrap font=Arial leftMargin=20 rightMargin=10 align=right|13:ab cd" => "14 32; 0 3 34 14 13 3 0 34 41 48 52; 3 2 34 14 13 3 0 34 41 48",
			"w200.6 input font=Arial align=center|13:ab cd" => "32 16; 0 5 84 32 13 3 0 84 91 98 102 109 116"
		]);
	}

	// The least size of a font of Windows is 2, its letters are not joined, and their spacing is of whole pixels
	public function test_deviceLooks()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		check([
			"w100 font=Arial|0:Wa^b" => "7 2; 0 4 2 7 2 0 0 2 4 5 8 9",
			"w100 font=Arial|1:Wi@a^b" => "7 2; 0 6 2 7 2 0 0 2 . 4 6 7 8 9",
			"w100 font=Times+New+Roman|1:Wi@a^b" => "11 2; 0 6 2 11 2 0 0 2 4 5 7 8 12 13",
			"w100 font=Arial|1:W|2:W|1:W" => "6 2; 0 3 2 6 2 0 0 2 4 6 8",
			"w100 font=Arial|2:Wi@a^b" => "7 2; 0 6 2 7 2 0 0 2 . 4 6 7 8 9",
			"w100 font=Arial|3:Wi@a^b" => "12 4; 0 6 2 12 3 1 0 2 5 6 9 11 12 14",
			"w100 font=Arial|1.5:Wa" => "3 2; 0 2 2 3 2 0 0 2 4 5",
			"w100 font=Arial|2.5:Wa" => "3 2; 0 2 2 3 2 0 0 2 4 5",
			"w200 font=Calibri|20:fi ffi tti" => "57 24; 0 10 2 57 19 5 0 2 8 13 18 24 30 35 40 47 54 59",
			"w200 font=Calibri letterSpacing=1|20:fi ffi tti" => "67 24; 0 10 2 67 19 5 0 2 9 15 21 28 35 41 47 55 63 69",
			"w200 font=Arial letterSpacing=1.4|13:abc" => "24 16; 0 3 2 24 13 3 0 2 10 18 26",
			"w200 font=Arial letterSpacing=1.6|13:abc" => "27 16; 0 3 2 27 13 3 0 2 11 20 29",
			"w200 font=Arial letterSpacing=-1.5|13:abc" => "15 16; 0 3 2 15 13 3 0 2 7 12 17",
			"w200 font=Arial letterSpacing=0.5|13:abc" => "21 16; 0 3 2 21 13 3 0 2 9 16 23",
			"w200 font=Arial letterSpacing=1.5|13:abc" => "27 16; 0 3 2 27 13 3 0 2 11 20 29",
			"w200 font=Arial letterSpacing=2.5|13:abc" => "27 16; 0 3 2 27 13 3 0 2 11 20 29",
			"w200 font=Arial letterSpacing=-2.5|13:abc" => "15 16; 0 3 2 15 13 3 0 2 7 12 17",
			"w200 font=Arial|13:a^b" => "29 16; 0 3 2 29 13 3 0 2 9 24 31",
			"w200 font=Arial bold|13:AVab" => "34 16; 0 4 2 34 13 3 0 2 11 20 28 36",
			"w200 font=Arial italic|13:AVab" => "33 16; 0 4 2 33 13 3 0 2 11 20 27 35",
			"w200 font=Arial bold italic|13:AVab" => "34 16; 0 4 2 34 13 3 0 2 12 21 28 36",
			"w200 font=Arial|13:a^\u0301b" => "29 16; 0 4 2 29 13 3 0 2 9 . 24 31",
			"w200 font=Arial|13:a~\u0301b" => "7 32; 0 2 2 7 13 3 0 2 . 9; 2 2 2 7 13 3 0 . 2 9",
			"w200 font=Arial|20:a中b" => "42 23; 0 3 2 42 19 4 0 2 13 33 44",
			"w200 font=Arial|20:a\u0301b" => "22 23; 0 3 2 22 19 4 0 2 . 13 24",
			"w200 font=Arial|20:x\u0301b" => "20 23; 0 3 2 20 19 4 0 2 . 11 22",
			"w200 font=Arial letterSpacing=3|20:a\u0301b" => "31 23; 0 3 2 31 19 4 0 2 16 19 33",
			"w100 font=Arial letterSpacing=2|20:שָׁב" => "33 23; 0 4 2 33 19 4 0 2 18 20 22 35",
			"w14 wrap font=Arial|20:a\u0301a\u0301a\u0301" => "11 138; 0 1 2 11 19 4 0 2 13; 1 1 2 0 19 4 0 .; 2 1 2 11 19 4 0 2 13; 3 1 2 0 19 4 0 .; 4 1 2 11 19 4 0 2 13; 5 1 2 0 19 4 0 ."
		]);
	}
}
#end
