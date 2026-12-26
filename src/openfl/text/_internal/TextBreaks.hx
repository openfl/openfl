package openfl.text._internal;

#if !flash
/**
	Where a text can be taken apart: into atoms, lines and words.

	An atom is what the caret moves over and what a line has whole. The rules are
	those of UAX 29 for clusters and words and of UAX 14 for lines, as AIR 32
	has them. These are the rules of about Unicode 7, and the comments below say
	where it differs from them.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text._internal.TextUnicode)
@SuppressWarnings("checkstyle:FieldDocComment")
class TextBreaks
{
	// The classes for lines, by the letters they have in the table below, with their
	// names in UAX 14
	private static inline var AL:Int = 1; // letters, and the symbols that act as them
	private static inline var B2:Int = 0; // em dash
	private static inline var BA:Int = 2; // a break after: hyphens, most spaces
	private static inline var BB:Int = 6; // a break before
	private static inline var BK:Int = 11; // line ends
	private static inline var CB:Int = 25; // inline objects
	private static inline var CL:Int = 3; // closing brackets, comma and full stop of East Asia
	private static inline var CM:Int = 13; // marks and formatting characters
	private static inline var CP:Int = 18; // ) and ]
	private static inline var EX:Int = 24; // ! and ?
	private static inline var GL:Int = 7; // no-break space
	private static inline var HL:Int = 8; // Hebrew letters
	private static inline var HY:Int = 12; // hyphen-minus, soft hyphen
	private static inline var ID:Int = 19; // ideographs, syllables, emoji
	private static inline var IN:Int = 5; // ellipsis
	private static inline var IS:Int = 9; // . , : ;
	private static inline var NS:Int = 14; // what does not start a line: small kana, iteration marks
	private static inline var NU:Int = 4; // digits
	private static inline var OP:Int = 21; // opening brackets
	private static inline var PO:Int = 15; // %, degree and cent signs
	private static inline var PR:Int = 16; // currencies, +, minus and \
	private static inline var QU:Int = 17; // quotation marks
	private static inline var RI:Int = 22; // the letters that make flags
	private static inline var SP:Int = 23; // space
	private static inline var SY:Int = 20; // slash
	private static inline var TAB:Int = 27;
	private static inline var WJ:Int = 10; // word joiner
	private static inline var ZW:Int = 26; // zero width space

	// The classes for words: letters, Hebrew letters, digits, Katakana, what joins letters
	// or digits or both, the low line, marks, a double quote, and the rest
	private static inline var W_LETTER:Int = 12;
	private static inline var W_HEBREW:Int = 8;
	private static inline var W_DIGIT:Int = 4;
	private static inline var W_KATAKANA:Int = 11;
	private static inline var W_MID_LETTER:Int = 13;
	private static inline var W_MID_DIGIT:Int = 14;
	private static inline var W_MID_BOTH:Int = 2;
	private static inline var W_LOW_LINE:Int = 31;
	private static inline var W_MARK:Int = 24;
	private static inline var W_QUOTE:Int = 17;

	// The classes for lines of a TextField, which are sums of these: a line may end on both sides of the
	// character, but it may not begin with it, or not end with it
	private static inline var F_ANY:Int = 1;
	private static inline var F_NO_BEGIN:Int = 2;
	private static inline var F_NO_END:Int = 4;

	// The classes of every character, as runs. See TextUnicode.MARKS. A mark can have
	// the class of what is before it here, to keep the runs long
	private static var LINE_CLASSES:String = "9M[4KiMWXQAPOAQURAPILITaD2I3AXrAUPRtAUBCA6MKqMGUO3P5AQAL2AOP2AF6AQ3AUegAF3AFiAF4eAIeiAI3B2A1bP2B6AaXzHmA3O2IdAXMA2X1sAaDO2xAXrAaD5"
		+ "iAaD1aAIXa2A2BaD3aAaD2A2O5AOAP2yAcD38AaDA8P31AaD3aAaD9AP30AhD33AbD39AaD9AO30AeD23APgAaD13B27AcD11A4FA2FG2FBG5XGAXbAaDaA2B4AUCU3C1x"
		+ "A3B1iA2BgA2FBF5A13G1sAaD2B1wAaD2uA74S9tAB4eABhrABqAU4C23A3B1zAbB44A2BNABABP4AgDiA2X2BFA2X4A2GgD84A2XaD3kAaD4mAwD4wAaD2BA4B27AaD3lA"
		+ "5BdD3AaD10A2BotAF2A7BG3B3Z2MBG2B@3A2QU3QUQ4A3EB2K5MG8OA2QA2N6AIUC3NcABA4BA3BJ5AaMdAUCeAU2CgA7POePO4PO1wP3AO5AOcAP6zA2P6sAUCUCeA2Sd"
		+ "AUC5hA4SekA4SgA2S2ASA6SpA3S18ASmAS1pAcS4ASA3SA2S3A2S2AS2A3S8AS6A5SA4S2A8S3A6S25A6QA2X4AUCUCUCUCUCUCUC27AUCvAUCUCUCUCUCb7AUCUCUCUCU"
		+ "CUCUCUCUCUCUC1rAUCUCwAUCl7AX3BAXB34AgB3kAeQ8BABUB2A2Q2A2QUCUCUCUC4BXA2BA2B5A2@3BA2BUiAUCUCUCUCzAaoSB2C2SN2SUCUCUCUCUC2SUCUCUCUCNU2"
		+ "ClSM5S2N4SNSNSNSNSNpSNvSNSNSN6SN6S2N4S4NS2NSNSNSNSNpSNvSNSNSN6SN6S2N4S4N6pSgN20S8AlolSNxmS1aA2B7hABXBgAaD5lAdB8oAO1nA2FcX24A2ByDeA"
		+ "aD10A2B1cA10S1vA3B6AeDiAaD2eAcDA3B40A2B6xA5BgDa9sS4xsAe8StA1fHdqACU4vAYcAOjAI2C2I2XUCnE5SUCUCUCUCUCUCUCUC2SUC7SCSCS2N2XSUCUCUCaSPO"
		+ "5S3zAJSX2SPO2SUC2SCSCbS2N3SXrSUSCtSUSCSU2CU2CNAaN33AOP3S3PhA3MYwzAgD1ogAqDm4AbD24AMfA3MwAjD1fAaD40AaD7qAlD97AaD3aA4wD5sAgD2oA1sD1c"
		+ "AaDbqAaD2uA28DggAgD28AaD6uAgD1sA8wD34A2oD41sAhM8vjA1cgDgwAeD2aAgD3kAbDetA5sDfhcA31cM6oAgDvnAgM18rA1eD1tsAeDbmAfDdtA68DxAeDnlAeD1b6"
		+ "A74S6eAqVbgS2AnS2A5SA1qS5A4gSASASAaSAS2A25S7AgSeAdSoA3uS8AoS6A2eS12A3Q3N4A3kSe8Ae8S6oAswDgutdS1ekfM";
	private static var FIELD_CLASSES:String = "s@4B@B6@DB2@B@Bb@2B3@Br@D@Bt@D@By@Bv3@1cA2h@B3a@1neA2C4wAG19AECEC1gdAEC8nACA5C17pAef@F9@F8@D3@Dg@Fc@B7@BDB1i@DBe@DBhd@15AEC2jaA2C2"
		+ "AC2AECECECECEC2AECECECE2CE2CxACACACACACpACvACACAC6ACcA4C2ACACACACACpACvACACAC6AC6A2C4ACAC14cgAEC6tAECECECECECECECECbACACA4CAECECEC"
		+ "4iAC6AEC2ACACbA2C3ACrAEACtAEAC3ACE3CA6CA";
	private static var WORD_CLASSES:String = "yOQ4OB4ONOBOaDMN5OqL4O_OqL1bOL2OX7OLOM2OL5OnLOvLOcqL4OcL5OM8O5L7OLOL3lO5LO8LN5L2OLM32LO3vL8O5sL6O15LN1yOzHLcM6X6O2NeOX3O1sLaDODNO2"
		+ "uLO8LX7O4L5O2LaD3L2OLfOX4wLaD18L2ONO4L2O1cLgOuL2O14LO7LgX1uLyX2oL2OaDO39LaD2LaOL8O2pLcD4LfO2pLaD9O31LaDOLhO2rLaDlO2pLhD9O4LO2pLbD2"
		+ "mL5O4L7O7LaDaO30LeD2kOaD3aOcD10OLvOaDmO1xL3O1iL31OkXOaDoO3X2O7XlObXOXaD4X2O2jLOh0LwOgLgO2oLOh8L2OhLOqL5O23L3O1zLbO1sL2oOgDuO2XgD80"
		+ "L6OaD3kOaD12OuL1vOvXwD2tO21L2OaD15O19LaD1uL4O1nL5OdD3LaD10L2O1sL15Ok4LOL3ObL3OdL3OdL5ObLhO2X8O2BaOB2OM2O5XgO2_3ONfO_bOgXO3LbOLgOgL"
		+ "2qOL4OL2OaLOL3O5L6OLOLOLO4LObL2O4L5O5L4OLhO15LmlO1gL1eeO6dL6OeL7O34LgO3kL1bOLd1OL17O5K5O2L2mO2K3O2jKO9K3vLgOwL1cOgK5sO1bKO2gKlgoOw"
		+ "gL1sO1aL2O7hL3OgLaD21LcO37L11O9L2O2vL2O4dLoO1gLeO24L2OyD6L3OLO3LaD10L2O1bLO2pLeOLeDiOaD6O28LcDvO3X2qOgL2O2xLOeL6O3fL5OgD8owL6wwOtL"
		+ "cHO12H2qLxOa3LiO3jLxOcLkON2OMNuO2_oO3_NO2BNMqO3zL2X6OB4ONOBbOMN5OqL4O_OqLbO1mK1sLpO3X4O74L1sO1hL7fO2pLvOwLdO36LO1cLO5rLgD5bLOknL9O"
		+ "nL9O13L1lOrL5OmLaOvL1tO1oL2O2L1sO1sLwOtL3OtLzO8LOyLlO1lL7OoL8OoL8OpL2vO6yL6O1cLqD10LOvL6qO19L3O31LaO16LvOmL16OlLrO2vLvObD22L2OXfO3"
		+ "XwLjD1fLaD4O1cL2O27LbOaDLOLzO1kL7O2yL7O1sLlD5rL18O23L5OaD5O2vLO9L4wD1tLnO2xL3OcLgDwO1lL7O1sDwLgXaD6O6zL2tO1sLaDlO1xLcO28D1uLO2kLhO"
		+ "22L3OLiO28L5cOxLfOgD1tLfOaDoO66LgD1sL8wDnLbO1tLdO2oDgL1sOvkLgO29dLfOtsLhX8vjL1cgDgwLeD2O28LgD11LbO1jL9O4LcObD8OeiL3O5sD1sL3kO6aLOf"
		+ "5lL4O31cX6oOgDvnOgXhpOjlLOpLOvLOpLOvLOpLOvLOpLOvLOpLOaL1eD1dsOg0LeDL8xO2oLfDcxOwL68DxLeDddO6fL1lO28LeDwyO6oLg0OqL6OqL6OqL21yOswDgu"
		+ "tdO1ekfX";

	// The signs that join two consonants of India and its neighbours, each with the first
	// and the last consonant of its script, and those that it has apart from the others
	private static var VIRAMAS:Array<Array<Int>> = [
		[0x094D, 0x0915, 0x0939, 0x0958, 0x0961, 0x097B, 0x097F],
		[0x09CD, 0x0995, 0x09B9, 0x09CE, 0x09CE, 0x09DC, 0x09E1, 0x09F0, 0x09F1],
		[0x0A4D, 0x0A15, 0x0A39, 0x0A59, 0x0A5E],
		[0x0ACD, 0x0A95, 0x0AB9, 0x0AE0, 0x0AE1],
		[0x0B4D, 0x0B15, 0x0B39, 0x0B5C, 0x0B5F, 0x0B71, 0x0B71],
		[0x0BCD, 0x0B95, 0x0BB9],
		[0x0C4D, 0x0C15, 0x0C39, 0x0C60, 0x0C61],
		[0x0CCD, 0x0C95, 0x0CB9, 0x0CDE, 0x0CE1],
		[0x0D4D, 0x0D15, 0x0D39, 0x0D60, 0x0D61],
		[0x0DCA, 0x0D9A, 0x0DC6],
		[0x1039, 0x1000, 0x1020, 0x1050, 0x1055],
		[0x17D2, 0x1780, 0x17A2],
		[0x1B44, 0x1B13, 0x1B33, 0x1B45, 0x1B4B]
	];

	private static var __fieldClasses:Array<Int>;
	private static var __lineClasses:Array<Int>;
	private static var __wordClasses:Array<Int>;

	/**
		Whether a line of a TextField may end before a character. Flash ends one after a
		space and a hyphen, and on both sides of what is not of the alphabets of Europe and
		Israel. Of that it only knows what may not begin a line, as a closing bracket, or
		not end it.
		There have to be characters on both sides of the index.
	**/
	public static function canBreakFieldBefore(units:Array<Int>, index:Int):Bool
	{
		var before = units[index - 1], after = units[index];
		if (after == 0x20 || after == 0xA0) return false;
		if (before == 0xA0)
		{
			// what follows a no-break space is only apart from it after a space or a hyphen
			while (before == 0xA0 && index > 1)
			{
				index--;
				before = units[index - 1];
			}
			return before == 0x20 || before == 0x2D;
		}
		if (before == 0x20) return true;

		if (__fieldClasses == null) __fieldClasses = TextUnicode.__readTable(FIELD_CLASSES);
		var beforeClass = TextUnicode.__getClass(__fieldClasses, before), afterClass = TextUnicode.__getClass(__fieldClasses, after);
		if ((beforeClass | afterClass) & F_ANY == 0) return before == 0x2D;
		return beforeClass & F_NO_END == 0 && afterClass & F_NO_BEGIN == 0;
	}

	/**
		Whether a line may end before the unit at the index, and the next one begin
		with it. A line end has to be there after a mandatory break.

		A space never begins a line, so there is no opportunity before one, and the
		one after the spaces is found from what is before them.
	**/
	public static function canBreakBefore(units:Array<Int>, index:Int):Bool
	{
		if (index <= 0 || index >= units.length || !isAtomStart(units, index)) return false;

		var after = __getLineClass(units, index);
		var i = __getPrevious(units, index);
		var before = __getLineClass(units, i);

		// LB4 to LB7. A line may end after a tab, whatever follows but another one
		if (before == BK) return true;
		if (after == BK) return false;
		if (before == TAB) return after != TAB;
		if (after == SP || after == ZW) return false;
		if (after == TAB) after = BA;

		var spaces = before == SP;

		while (before == SP && i > 0)
		{
			i = __getPrevious(units, i);
			before = __getLineClass(units, i);
		}

		// LB8
		if (before == ZW) return true;

		// LB9 and LB10: a mark goes with what is before it, or is a letter if that is a
		// space, which is what it is drawn on. So is a soft hyphen after a space
		if (after == CM)
		{
			if (!spaces) return false;
			after = AL;
		}

		while (before == CM || (before == HY && units[i] == 0xAD))
		{
			var j = __getPrevious(units, i);
			var type = j >= 0 ? __getLineClass(units, j) : SP;

			if (type == SP || type == ZW || type == BK)
			{
				before = AL;
				break;
			}

			if (before == HY) break;

			i = j;
			before = type == TAB ? BA : type;
		}

		// LB11 to LB17: these hold across spaces, but for the first two
		if (after == WJ) return spaces;
		if (after == GL) return spaces || before == BA || before == HY;
		if (!spaces && (before == WJ || before == GL)) return false;

		if (after == CL || after == CP || after == EX || after == IS || after == SY) return false;
		if (before == OP) return false;
		if (before == QU && after == OP) return false;
		if ((before == CL || before == CP) && after == NS) return false;
		if (before == B2 && after == B2) return false;

		// LB18 to LB20
		if (spaces) return true;
		if (before == QU || after == QU) return false;
		if (before == CB || after == CB) return true;

		// LB21
		if (after == BA || after == HY || after == NS || before == BB) return false;

		if (before == BA || before == HY)
		{
			// LB21a: a hyphen in a Hebrew word
			if (i > 0 && __getBase(units, __getPrevious(units, i)) == HL)
			{
				return units[i] == 0xAD && (after == PO || after == PR);
			}

			return !(before == HY && after == NU);
		}

		var letterBefore = before == AL || before == HL;
		var letterAfter = after == AL || after == HL;

		// LB22
		if (after == IN) return !(letterBefore || before == ID || before == IN || before == NU || before == RI);

		switch (before)
		{
			case AL, HL:
				// LB23, LB28 and LB30. A currency or a percent sign after a letter does
				// begin a line, unlike in later versions of the rules
				return !(letterAfter || after == NU || after == OP);

			case NU:
				return !(letterAfter || after == NU || after == OP || after == PO || after == PR);

			case ID:
				return after != PO;

			case PR:
				if (after == OP) return !__isBeforeNumber(units, index);
				return !(letterAfter || after == ID || after == NU);

			case PO:
				if (after == OP) return !__isBeforeNumber(units, index);
				return !(letterAfter || after == NU);

			case CP:
				if (letterAfter || after == NU) return false;
				if (after == PO || after == PR) return !__isAfterNumber(units, i);
				return true;

			case CL:
				if (after == PO || after == PR) return !__isAfterNumber(units, i);
				return true;

			case IS:
				// LB25 and LB29
				if (letterAfter) return false;
				if (after == NU || after == PO || after == PR) return !__isAfterNumber(units, i);
				return true;

			case SY:
				// there is no exception for Hebrew letters, unlike LB21b
				if (after == NU || after == PO || after == PR) return !__isAfterNumber(units, i);
				return true;

			case RI:
				return after != RI;

			default:
				return true;
		}
	}

	/**
		The places where the atoms from `start` up to `end` begin.
	**/
	public static function getAtoms(units:Array<Int>, start:Int, end:Int):Array<Int>
	{
		var atoms:Array<Int> = [];

		for (i in start...end)
		{
			if (i == start || isAtomStart(units, i)) atoms.push(i);
		}

		return atoms;
	}

	/**
		Whether the unit at the index ends its line whatever the width is. Of a
		carriage return with a line feed that is the line feed.

		In AIR 32 a line tabulation, a form feed and U+0085 do as well.
	**/
	public static function isMandatoryBreak(units:Array<Int>, index:Int):Bool
	{
		var unit = units[index];

		if (unit == 0x0D) return units[index + 1] != 0x0A;

		return (unit >= 0x0A && unit <= 0x0C) || unit == 0x85 || unit == 0x2028 || unit == 0x2029;
	}

	/**
		Whether a word, or what is between two words, begins at the index. Both ends
		of the text are boundaries.
	**/
	public static function isWordBoundary(units:Array<Int>, index:Int):Bool
	{
		if (index <= 0 || index >= units.length) return true;
		if (!isAtomStart(units, index)) return false;

		// WB3a and WB3b
		if (isMandatoryBreak(units, index - 1) || isMandatoryBreak(units, index) || units[index] == 0x0D) return true;

		var after = __getWordClass(units, index);

		// WB4: marks and formatting characters go with what is before them
		if (after == W_MARK) return false;

		var i = __getPreviousWord(units, index);
		var before = __getWordClass(units, i);
		var letterBefore = before == W_LETTER || before == W_HEBREW;
		var letterAfter = after == W_LETTER || after == W_HEBREW;

		// WB5, WB8 to WB10, WB13 to WB13b
		if ((letterBefore || before == W_DIGIT) && (letterAfter || after == W_DIGIT)) return false;
		if (before == W_KATAKANA && after == W_KATAKANA) return false;

		if (after == W_LOW_LINE)
		{
			return !(letterBefore || before == W_DIGIT || before == W_KATAKANA || before == W_LOW_LINE);
		}

		if (before == W_LOW_LINE) return !(letterAfter || after == W_DIGIT || after == W_KATAKANA);

		// WB6, WB7 and WB12: what is between two letters or digits
		if (letterBefore)
		{
			if (before == W_HEBREW && units[index] == "'".code) return false;

			if (after == W_MID_LETTER || after == W_MID_BOTH)
			{
				var next = __getNextWord(units, index);
				return !(next == W_LETTER || next == W_HEBREW);
			}

			if (before == W_HEBREW && after == W_QUOTE) return __getNextWord(units, index) != W_HEBREW;
		}
		else if (before == W_DIGIT)
		{
			if (after == W_MID_DIGIT || after == W_MID_BOTH) return __getNextWord(units, index) != W_DIGIT;
		}
		else if (letterAfter || after == W_DIGIT)
		{
			i = __getPreviousWord(units, i);
			var first = i >= 0 ? __getWordClass(units, i) : 0;

			if (after == W_DIGIT) return !(first == W_DIGIT && (before == W_MID_DIGIT || before == W_MID_BOTH));

			if (before == W_MID_LETTER || before == W_MID_BOTH) return !(first == W_LETTER || first == W_HEBREW);
			if (before == W_QUOTE) return !(first == W_HEBREW && after == W_HEBREW);
		}

		return true;
	}

	/**
		The class for lines of what a mark or a formatting character goes with.
	**/
	@:noCompletion private static function __getBase(units:Array<Int>, index:Int):Int
	{
		var type = __getLineClass(units, index);

		while (type == CM && index > 0)
		{
			index = __getPrevious(units, index);
			type = __getLineClass(units, index);
		}

		return type;
	}

	@:noCompletion private static function __getLineClass(units:Array<Int>, index:Int):Int
	{
		var code = TextUnicode.getCodePoint(units, index);

		if (__lineClasses == null)
		{
			__lineClasses = TextUnicode.__readTable(LINE_CLASSES);
			__wordClasses = TextUnicode.__readTable(WORD_CLASSES);
		}

		return __isMark(code) ? CM : TextUnicode.__getClass(__lineClasses, code);
	}

	/**
		The start of the code point before an index.
	**/
	@:noCompletion private static function __getPrevious(units:Array<Int>, index:Int):Int
	{
		return index > 1 && TextUnicode.isSurrogatePair(units, index - 2) ? index - 2 : index - 1;
	}

	@:noCompletion private static function __getNextWord(units:Array<Int>, index:Int):Int
	{
		var type = W_MARK;

		while (type == W_MARK)
		{
			index += TextUnicode.isSurrogatePair(units, index) ? 2 : 1;
			if (index >= units.length || isMandatoryBreak(units, index)) return 0;
			type = __getWordClass(units, index);
		}

		return type;
	}

	/**
		The start of the character before an index that is not a mark or a formatting
		one, or of the first character of the text if they all are. A line end is no mark,
		so that none of another line is looked at.
	**/
	@:noCompletion private static function __getPreviousWord(units:Array<Int>, index:Int):Int
	{
		index = __getPrevious(units, index);
		while (index > 0 && __getWordClass(units, index) == W_MARK) index = __getPrevious(units, index);
		return index;
	}

	@:noCompletion private static function __getWordClass(units:Array<Int>, index:Int):Int
	{
		var code = TextUnicode.getCodePoint(units, index);

		if (__wordClasses == null) __getLineClass(units, index);

		return __isMark(code) ? W_MARK : TextUnicode.__getClass(__wordClasses, code);
	}

	/**
		Whether what is at the index, a separator or a closing bracket, belongs to a
		number: UAX 14 has a break after it if not.
	**/
	@:noCompletion private static function __isAfterNumber(units:Array<Int>, index:Int):Bool
	{
		var type = __getBase(units, index);

		while (index > 0)
		{
			index = __getPrevious(units, index);
			var previous = __getLineClass(units, index);

			if (previous == CM) continue;
			if (previous == NU) return true;
			if (previous != IS && previous != SY) return false;
		}

		return false;
	}

	/**
		Whether the bracket at the index has a digit after it. A sign goes with such a
		bracket, and not with another one, unlike in the simple form of LB25.
	**/
	@:noCompletion private static function __isBeforeNumber(units:Array<Int>, index:Int):Bool
	{
		var type = CM;

		while (type == CM)
		{
			index += TextUnicode.isSurrogatePair(units, index) ? 2 : 1;
			if (index >= units.length) return false;
			type = __getLineClass(units, index);
		}

		return type == NU;
	}

	/**
		The Hangul letters that make a syllable: 1 for one that begins it, 2 for a
		vowel, 3 for one that ends it, 4 for a syllable that is open and 5 for one
		that is closed. 0 is anything else.
	**/
	@:noCompletion private static function __getHangul(unit:Int):Int
	{
		if (unit < 0x1100 || unit > 0xD7FB) return 0;
		if (unit < 0x1160) return 1;
		if (unit < 0x11A8) return 2;
		if (unit < 0x1200) return 3;
		if (unit >= 0xA960 && unit < 0xA97D) return 1;
		if (unit < 0xAC00) return 0;
		if (unit < 0xD7A4) return (unit - 0xAC00) % 28 == 0 ? 4 : 5;
		if (unit < 0xD7B0) return 0;
		return unit < 0xD7C7 ? 2 : unit < 0xD7CB ? 0 : 3;
	}

	// Two vowel signs of Thai and Lao belong to the atom before, but are letters otherwise
	@:noCompletion private static inline function __isMark(code:Int):Bool
	{
		return code != 0x0E33 && code != 0x0EB3 && TextUnicode.isMark(code);
	}

	/**
		Whether an atom begins at the index: a character with its marks, a consonant of India with
		those that are joined to it, a syllable of Hangul letters or a row of flags. There has
		to be a character before the index.
	**/
	public static function isAtomStart(units:Array<Int>, index:Int):Bool
	{
		var unit = units[index];

		// a letter of Latin, Greek or Cyrillic always is
		if (unit < 0x300) return unit != 0x0A || units[index - 1] != 0x0D;
		if (TextUnicode.isSurrogatePair(units, index - 1)) return false;

		var code = TextUnicode.getCodePoint(units, index);

		if (TextUnicode.isMark(code))
		{
			// but not on what is not drawn: a control or formatting character
			var previous = __getPrevious(units, index);

			switch (__getLineClass(units, previous))
			{
				case BK, TAB, WJ, ZW: return true;
				case HY: return units[previous] == 0xAD;
				case CM: return !TextUnicode.isMark(TextUnicode.getCodePoint(units, previous));
				default: return false;
			}
		}

		// All the letters of flags that follow each other are one atom in AIR 32, and
		// not two and two as in Unicode 9
		if (code >= 0x1F1E6 && code <= 0x1F1FF)
		{
			var previous = TextUnicode.getCodePoint(units, __getPrevious(units, index));
			return previous < 0x1F1E6 || previous > 0x1F1FF;
		}

		var hangul = __getHangul(code);

		if (hangul != 0)
		{
			var previous = __getHangul(units[index - 1]);

			return switch (previous)
			{
				case 1: hangul == 3;
				case 2, 4: hangul != 2 && hangul != 3;
				case 3, 5: hangul != 3;
				default: true;
			}
		}

		// A consonant goes with the one before it if there is a virama of the same script
		// between them, as in Unicode 15.1, but in more scripts
		if (code >= 0x0915 && code <= 0x1B4B)
		{
			for (virama in VIRAMAS)
			{
				var i = 1;

				while (i < virama.length)
				{
					if (code >= virama[i] && code <= virama[i + 1])
					{
						var j = index - 1;

						while (j > 0 && units[j] != virama[0] && TextUnicode.isMark(units[j])) j--;

						return j <= 0 || units[j] != virama[0];
					}

					i += 2;
				}
			}
		}

		return true;
	}
}
#end
