package openfl.text._internal;

#if !flash
#if (lime_cffi && !macro)
import lime.text.harfbuzz.HB;
import lime.text.harfbuzz.HBBuffer;
import lime.text.harfbuzz.HBBufferClusterLevel;
import lime.text.harfbuzz.HBBufferContentType;
import lime.text.harfbuzz.HBDirection;
import lime.text.harfbuzz.HBFeature;
import lime.text.harfbuzz.HBFTFont;
import lime.text.harfbuzz.HBLanguage;
#end

/**
	Turns characters into the glyphs of a font: which glyphs, of which
	characters, how wide and where. HarfBuzz does it on native targets. A
	browser only tells how wide text is, so there each character is its own glyph,
	and its width comes from what it adds to the characters beside it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text._internal.TextFace)
@SuppressWarnings("checkstyle:FieldDocComment")
class TextShaper
{
	#if (lime_cffi && !macro)
	private static var __buffer:HBBuffer;
	private static var __language:HBLanguage;

	#if (lime < "8.4.0")
	// The cluster of a character that is not in the text. Those of the text are all below it
	private static inline var __ADDED:Int = 0x3FFFFFFF;
	#end
	#end

	/** Whether the font has no glyph for a character of the text, be it a wide space that is made of the ordinary one. **/
	public static function isMissing(face:TextFace, glyphs:TextGlyphs, index:Int, units:Array<Int>):Bool
	{
		var glyph = glyphs.glyphs[index];
		#if (lime_cffi && !macro)
		if (glyphs.advances[index] != 0 && __isMadeOfSpace(__getSpaceGlyph(face), units, glyph, glyphs.clusters[index], glyphs.advances[index])) return true;
		#end
		return glyph == 0;
	}

	/** The number of a character's glyph in a font, or 0 where it has none. **/
	public static function getGlyph(face:TextFace, codePoint:Int):Int
	{
		#if (lime_cffi && !macro)
		var info = __shape(face.__getDesignFont(), [codePoint], 0, 1, false, null);
		return info.length == 0 ? 0 : info[0];
		#else
		return codePoint;
		#end
	}

	/**
		Shapes the UTF-16 units from `begin` to `end`, all of one font, script
		and direction.

		@param features OpenType features to turn on or off, as `"kern=0"`.
		@return The glyphs in the order of the text, right to left text too.
	**/
	public static function shape(face:TextFace, units:Array<Int>, begin:Int, end:Int, rightToLeft:Bool, features:Array<String>):TextGlyphs
	{
		var result = new TextGlyphs();
		if (begin >= end) return result;

		#if (lime_cffi && !macro)
		if (face.font == null || face.font.src == null) return result;

		var info = __shape(face.__getDesignFont(), units, begin, end, rightToLeft, features);
		var known = face.__designAdvances;
		var space = __getSpaceGlyph(face);
		var missing = false;
		var i = 0;
		while (i < info.length)
		{
			if (!known.exists(info[i]) && !__isMadeOfSpace(space, units, info[i], info[i + 1], info[i + 2])) missing = true;
			i += 5;
		}
		if (missing) __learn(known, space, face.__getDesignFont(), units, begin, end, rightToLeft, features, info);

		#if (lime < "8.4.0")
		// HarfBuzz has kerned it then, as Lime can't tell it not to
		var kerned = features == null || features.indexOf("kern=0") == -1;
		#end

		// HarfBuzz gives right to left text from the left
		i = rightToLeft ? info.length - 5 : 0;
		while (i >= 0 && i < info.length)
		{
			var advance = Math.round(info[i + 2] / 64), isMade = __isMadeOfSpace(space, units, info[i], info[i + 1], info[i + 2]);
			#if (lime < "8.4.0")
			if (!kerned && !isMade) advance = known.get(info[i]);
			#end
			result.glyphs.push(info[i]);
			result.clusters.push(info[i + 1]);
			result.advances.push(advance);
			result.kernings.push(isMade ? 0 : advance - known.get(info[i]));
			result.xOffsets.push(info[i + 3] / 64);
			result.yOffsets.push(info[i + 4] / 64);
			i += rightToLeft ? -5 : 5;
		}
		#elseif (js && html5)
		__shapeInBrowser(face, units, begin, end, features, result);
		#end

		return result;
	}

	/** The widths, in whole pixels, that a TextField gives the glyphs of a font of the system. **/
	public static function getHintedAdvances(face:TextFace, glyphs:TextGlyphs, units:Array<Int>, begin:Int, end:Int, rightToLeft:Bool,
			features:Array<String>, size:Int):Array<Int>
	{
		var result:Array<Int> = [];

		#if (lime_cffi && !macro)
		var known = face.__hintedAdvances.get(size);
		if (known == null)
		{
			known = new Map();
			face.__hintedAdvances.set(size, known);
		}
		var space = __getSpaceGlyph(face);
		for (i in 0...glyphs.glyphs.length)
		{
			if (!known.exists(glyphs.glyphs[i]) && !__isMadeOfSpace(space, units, glyphs.glyphs[i], glyphs.clusters[i], glyphs.advances[i]))
			{
				var hbFont = face.__getHintedFont(size);
				__learn(known, space, hbFont, units, begin, end, rightToLeft, features, __shape(hbFont, units, begin, end, rightToLeft, features));
				break;
			}
		}
		for (i in 0...glyphs.glyphs.length)
		{
			var isMade = __isMadeOfSpace(space, units, glyphs.glyphs[i], glyphs.clusters[i], glyphs.advances[i]);
			var advance = isMade ? null : known.get(glyphs.glyphs[i]);
			result.push(advance != null ? advance : Math.round((glyphs.advances[i] - glyphs.kernings[i]) * size / face.unitsPerEM));
		}
		#else
		for (i in 0...glyphs.glyphs.length)
		{
			result.push(Math.round((glyphs.advances[i] - glyphs.kernings[i]) * size / face.unitsPerEM));
		}
		#end

		return result;
	}

	/**
		A number for the script of a character, the same for characters that may
		be shaped together, or -1 for one that goes with any script.
	**/
	public static function getScript(codePoint:Int):Int
	{
		if (codePoint < 0x41) return -1;
		if (codePoint < 0x590)
		{
			if (codePoint < 0xC0) return (codePoint <= 0x5A || (codePoint >= 0x61 && codePoint <= 0x7A) || codePoint == 0xAA || codePoint == 0xBA) ? 0 : -1;
			if (codePoint == 0xD7 || codePoint == 0xF7 || (codePoint >= 0x2B0 && codePoint < 0x370)) return -1;
			if (codePoint < 0x370) return 0;
			return codePoint < 0x400 ? 1 : codePoint < 0x530 ? 2 : 3;
		}
		if (codePoint < 0x600) return 4;
		if (codePoint < 0x700 || (codePoint >= 0x750 && codePoint < 0x780) || (codePoint >= 0x8A0 && codePoint < 0x900)) return 5;
		if (codePoint < 0x900) return 6;
		if (codePoint < 0x1000) return 0x900 + ((codePoint - 0x900) >> 7);
		if (codePoint >= 0x1100 && codePoint < 0x1200) return 8;
		if (codePoint < 0x1E00) return codePoint >> 7;
		if (codePoint < 0x1F00) return 0;
		if (codePoint < 0x2000) return 1;
		if (codePoint < 0x2E80) return -1;
		if (codePoint < 0x3040) return codePoint < 0x3000 ? 7 : -1;
		if (codePoint < 0xA000) return 7;
		if (codePoint >= 0xAC00 && codePoint < 0xD7B0) return 8;
		if (codePoint >= 0xF900 && codePoint < 0xFB00) return 7;
		if (codePoint >= 0xFB00 && codePoint < 0xFB13) return 0;
		if (codePoint >= 0xFB1D && codePoint < 0xFB50) return 4;
		if ((codePoint >= 0xFB50 && codePoint < 0xFE00) || (codePoint >= 0xFE70 && codePoint < 0xFEFF)) return 5;
		if (codePoint >= 0x20000 && codePoint < 0x40000) return 7;
		return -1;
	}

	#if (lime_cffi && !macro)
	// Five numbers for each glyph: its number, its cluster, its advance and offsets in 64ths. One array is
	// quicker than an object for each glyph where text is long
	private static function __shape(hbFont:HBFTFont, units:Array<Int>, begin:Int, end:Int, rightToLeft:Bool, features:Array<String>):Array<Int>
	{
		if (__buffer == null)
		{
			__buffer = new HBBuffer();
			__language = new HBLanguage("en");
		}
		else
		{
			__buffer.reset();
		}

		#if (lime < "8.4.0")
		// Lime crashed on any feature before 8.4, but a zero width non-joiner between two letters
		// keeps them from being drawn as one glyph
		var apart = features != null && features.indexOf("liga=0") != -1;
		#end

		// Characters go in one by one with their index in the text as the cluster, since
		// the units of a String differ among targets, and their clusters with them
		var i = begin;
		while (i < end)
		{
			var codePoint = units[i];
			if (TextUnicode.isSurrogatePair(units, i))
			{
				__buffer.add(TextUnicode.getCodePoint(units, i), i);
				i += 2;
			}
			else if (TextParagraph.isInvisible(codePoint))
			{
				// left out, as what is on its sides is kerned and joined across it, and a font may have a sign for it
				i++;
			}
			else
			{
				__buffer.add(codePoint, i);
				i++;
				#if (lime < "8.4.0")
				// letters that join, as those of Arabic do, are no matter of this feature
				if (apart && i < end && getScript(codePoint) == 0 && getScript(units[i]) == 0) __buffer.add(0x200C, __ADDED);
				#end
			}
		}
		__buffer.contentType = HBBufferContentType.UNICODE;
		__buffer.direction = rightToLeft ? HBDirection.RTL : HBDirection.LTR;
		__buffer.language = __language;
		__buffer.guessSegmentProperties();
		__buffer.clusterLevel = HBBufferClusterLevel.CHARACTERS;

		var list:Array<HBFeature> = null;
		#if (lime >= "8.4.0")
		if (features != null)
		{
			list = [];
			for (feature in features)
			{
				list.push(new HBFeature(feature.substr(0, 4), Std.parseInt(feature.substr(5))));
			}
		}
		#end
		HB.shape(hbFont, __buffer, list);

		var info = __buffer.getGlyphInfo(), positions = __buffer.getGlyphPositions();
		var result = [];
		if (info == null || positions == null) return result;
		for (i in 0...info.length)
		{
			#if (lime < "8.4.0")
			if (info[i].cluster == __ADDED) continue;
			#end
			result.push(info[i].codepoint);
			result.push(info[i].cluster);
			result.push(positions[i].xAdvance);
			result.push(positions[i].xOffset);
			result.push(positions[i].yOffset);
		}
		return result;
	}

	private static function __getSpaceGlyph(face:TextFace):Int
	{
		if (face.__spaceGlyph == -1) face.__spaceGlyph = getGlyph(face, 0x20);
		return face.__spaceGlyph;
	}

	// What does not show, as a joiner, comes as the glyph of a space without a width, and a wide space that the font lacks
	// as that glyph with another one. Neither says how wide the glyph is
	private static inline function __isMadeOfSpace(space:Int, units:Array<Int>, glyph:Int, cluster:Int, advance:Int):Bool
	{
		return advance == 0 || (glyph == space && units[cluster] != 0x20 && units[cluster] != 0xA0);
	}

	// Finds how wide the glyphs are when nothing is kerned
	private static function __learn(known:Map<Int, Int>, space:Int, hbFont:HBFTFont, units:Array<Int>, begin:Int, end:Int, rightToLeft:Bool,
			features:Array<String>, shaped:Array<Int>):Void
	{
		#if (lime >= "8.4.0")
		var plain = __shape(hbFont, units, begin, end, rightToLeft, features == null ? ["kern=0"] : features.concat(["kern=0"]));
		var i = 0;
		while (i < plain.length)
		{
			if (!known.exists(plain[i]) && !__isMadeOfSpace(space, units, plain[i], plain[i + 1], plain[i + 2]))
			{
				known.set(plain[i], Math.round(plain[i + 2] / 64));
			}
			i += 5;
		}
		#else
		// Kerning can't be turned off, but a character alone has none
		for (i in begin...end)
		{
			var single = __shape(hbFont, units, i, i + 1, rightToLeft, null);
			if (single.length == 5 && !known.exists(single[0]) && !__isMadeOfSpace(space, units, single[0], single[1], single[2]))
			{
				known.set(single[0], Math.round(single[2] / 64));
			}
		}
		#end

		var i = 0;
		while (i < shaped.length)
		{
			if (!known.exists(shaped[i]) && !__isMadeOfSpace(space, units, shaped[i], shaped[i + 1], shaped[i + 2]))
			{
				known.set(shaped[i], Math.round(shaped[i + 2] / 64));
			}
			i += 5;
		}
	}
	#end

	#if (js && html5)
	private static function __shapeInBrowser(face:TextFace, units:Array<Int>, begin:Int, end:Int, features:Array<String>, result:TextGlyphs):Void
	{
		var kerning = features == null || features.indexOf("kern=0") == -1;
		var ligatures = features == null || features.indexOf("liga=0") == -1;

		// each character with the marks on it, and what follows it that does not show
		var starts = [];
		var i = begin;
		while (i < end)
		{
			var codePoint = TextUnicode.getCodePoint(units, i);
			if (starts.length == 0 || !(TextUnicode.isMark(codePoint) || TextParagraph.isInvisible(codePoint))) starts.push(i);
			i += codePoint >= 0x10000 ? 2 : 1;
		}
		starts.push(end);
		var count = starts.length - 1;

		var script = getScript(TextUnicode.getCodePoint(units, begin));
		for (i in begin...end)
		{
			if (script == -1) script = getScript(units[i]);
		}

		if (script == 5 || script == 6)
		{
			// Joined letters change with their neighbours, so a letter is as wide as what it adds to its word
			var word = 0, before = 0;
			for (i in 0...count)
			{
				if (TextUnicode.isSpace(units[starts[i]]))
				{
					word = i + 1;
					before = 0;
					__add(result, starts[i], face.__measure(TextUnicode.getString(units, starts[i], starts[i + 1]), false), 0);
					continue;
				}
				var width = face.__measure(TextUnicode.getString(units, starts[word], starts[i + 1]), kerning);
				__add(result, starts[i], width - before, 0);
				before = width;
			}
			return;
		}

		var i = 0;
		while (i < count)
		{
			var text = TextUnicode.getString(units, starts[i], starts[i + 1]);
			var width = face.__measure(text, false);

			var joined = 1;
			if (ligatures && script == 0 && text == "f" && i + 1 < count)
			{
				// Letters that a font may draw as one glyph. A zero width non-joiner between them keeps them apart
				for (length in [3, 2])
				{
					if (i + length > count) continue;
					var whole = TextUnicode.getString(units, starts[i], starts[i + length]);
					if (whole != "ffi" && whole != "ffl" && whole != "ff" && whole != "fi" && whole != "fl") continue;
					var apart = whole.split("").join("\u200C");
					var wholeWidth = face.__measure(whole, false);
					if (wholeWidth != face.__measure(apart, false))
					{
						__add(result, starts[i], wholeWidth, 0);
						joined = length;
						break;
					}
				}
			}
			if (joined == 1) __add(result, starts[i], width, 0);

			i += joined;
			if (kerning && i < count)
			{
				var last = TextUnicode.getString(units, starts[i - 1], starts[i]), next = TextUnicode.getString(units, starts[i], starts[i + 1]);
				var pair = last + next;
				var kern = face.__measure(pair, true) - face.__measure(pair, false);
				if (kern != 0)
				{
					result.advances[result.advances.length - 1] += kern;
					result.kernings[result.kernings.length - 1] += kern;
				}
			}
		}
	}

	private static function __add(result:TextGlyphs, cluster:Int, advance:Int, kerning:Int):Void
	{
		result.glyphs.push(-1);
		result.clusters.push(cluster);
		result.advances.push(advance + kerning);
		result.kernings.push(kerning);
		result.xOffsets.push(0);
		result.yOffsets.push(0);
	}
	#end
}

/** The glyphs of some text, one of each array to a glyph, in the units of the font's design. **/
@SuppressWarnings("checkstyle:FieldDocComment")
class TextGlyphs
{
	/** How far the pen goes on after the glyph. **/
	public var advances:Array<Int> = [];

	/** Where in the text the first of the glyph's characters is. **/
	public var clusters:Array<Int> = [];

	public var glyphs:Array<Int> = [];

	/** How much of the advance is kerning. **/
	public var kernings:Array<Int> = [];

	public var xOffsets:Array<Float> = [];
	public var yOffsets:Array<Float> = [];

	public function new() {}
}
#end
