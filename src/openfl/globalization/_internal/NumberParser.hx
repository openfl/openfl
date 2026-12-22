package openfl.globalization._internal;

#if !flash
// openfl.globalization has a StringTools of its own
import StringTools;

/**
	Finds a number or an amount of money in a text, for NumberFormatter and
	CurrencyFormatter.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class NumberParser
{
	/**
		The zeros of the digit sets, which are read whatever the formatter's
		own `digitsType` is.
	**/
	private static var ZEROS:Array<Int> = [
		0x0030, 0x0660, 0x06F0, 0x07C0, 0x0966, 0x09E6, 0x0A66, 0x0AE6, 0x0B66, 0x0BE6, 0x0C66, 0x0CE6, 0x0D66, 0x0E50, 0x0ED0, 0x0F20, 0x1040, 0x1090, 0x17E0,
		0x1810, 0x1946, 0x19D0, 0x1B50, 0x1BB0, 0x1C40, 0x1C50, 0xA620, 0xA8D0, 0xA900, 0xAA50, 0x104A0
	];

	private static inline var LEFT_PARENTHESIS:Int = 0x28;
	private static inline var RIGHT_PARENTHESIS:Int = 0x29;

	private static var __one:Float = 1.0;

	/**
		The number found.
	**/
	public var value(default, null):Float;

	/**
		Where the number found starts and ends in the text.
	**/
	public var start(default, null):Int;

	public var end(default, null):Int;

	/**
		The currency found with the number, empty for a number alone.
	**/
	public var currency(default, null):String;

	/**
		Whether the text is nothing but space.
	**/
	public var blank(default, null):Bool;

	private var __text:String;
	private var __codes:Array<Int>;
	private var __offsets:Array<Int> = [];
	private var __format:NumberText;
	private var __decimalSeparator:Array<Int>;
	private var __groupingSeparator:Array<Int>;
	private var __first:Int = 0;
	private var __last:Int;
	private var __magnitude:Float;

	public function new(text:String, format:NumberText)
	{
		__text = text;
		__format = format;
		__codes = __fold(CodePoints.split(text, __offsets));
		__decimalSeparator = __fold(CodePoints.split(format.decimalSeparator));
		__groupingSeparator = __fold(CodePoints.split(format.groupingSeparator));
		__last = __codes.length;
		while (__first < __last && __isBlank(__codes[__first]))
		{
			__first++;
		}
		while (__last > __first && __isBlank(__codes[__last - 1]))
		{
			__last--;
		}
		blank = __first == __last;
	}

	/**
		Finds the first number in the text.
	**/
	public function find():Bool
	{
		var negativePattern = __format.getNegativePattern();
		for (i in 0...__codes.length)
		{
			var next = __match(i, negativePattern);
			if (next >= 0)
			{
				start = __offsets[i];
				end = __offsets[next];
				return true;
			}
		}
		return false;
	}

	/**
		Reads the text as one number and nothing else but the space around it.
	**/
	public function matchNumber():Bool
	{
		currency = "";
		return __match(__first, ~/[ $]/g.replace(__format.getNegativePattern(), "")) == __last;
	}

	/**
		Reads the text as a number with a currency before or after it.
	**/
	public function matchCurrency():Bool
	{
		return __matchCurrency(__format.getNegativePattern(), true) || __matchCurrency(__format.getPositivePattern(), false);
	}

	private function __matchCurrency(pattern:String, negative:Bool):Bool
	{
		pattern = StringTools.replace(pattern, " ", "");
		var from = __first;
		var to = __last;
		if (__isDirection(from)) from++;
		if (from == to) return false;
		// a sign may be the currency's own first or last character only where
		// the pattern's sign is already beside it
		var signAtEdge = false;
		var signInside = false;
		var spaces = true;
		if (pattern.charAt(0) == "(")
		{
			if (__codes[from] != LEFT_PARENTHESIS || __codes[to - 1] != RIGHT_PARENTHESIS) return false;
			from++;
			to--;
			pattern = pattern.substr(1, 2);
			signAtEdge = true;
		}
		else if (pattern.charAt(0) == "-")
		{
			if (!__isMinus(__codes[from])) return false;
			from++;
			pattern = pattern.substr(1);
			signAtEdge = pattern == "$n";
			spaces = !signAtEdge;
		}
		else if (pattern.charAt(2) == "-")
		{
			if (!__isMinus(__codes[to - 1])) return false;
			to--;
			pattern = pattern.substr(0, 2);
			signAtEdge = pattern == "n$";
		}

		var numberStart = from;
		var numberEnd = -1;
		while (numberStart < to && (numberEnd = __matchNumber(numberStart)) < 0)
		{
			numberStart++;
		}
		if (numberEnd < 0) return false;

		var before = pattern.charAt(0) == "$";
		if (before ? numberEnd != to : numberStart != from) return false;
		if (before) to = numberStart; else from = numberEnd;
		if (pattern.length == 3)
		{
			if (from == to || !__isMinus(__codes[before ? to - 1 : from])) return false;
			if (before) to--; else from++;
			signInside = true;
			spaces = before;
		}
		if (from == to) return false;

		// one space beside the number belongs neither to it nor to the currency
		var gap = __isSpace(__codes[before ? to - 1 : from]);
		if (gap)
		{
			if (before) to--; else from++;
			if (from == to) return false;
		}
		var edge = __codes[before ? from : to - 1];
		if (!signAtEdge && __isSign(edge)) return false;
		if (!gap && !signInside && __isSign(__codes[before ? to - 1 : from])) return false;
		if (__isBlank(edge) && (before || to - from > 1)) return false;
		for (i in (before ? from : from + 1)...to)
		{
			if (!spaces && __isBlank(__codes[i])) return false;
		}
		currency = __text.substring(__offsets[from], __offsets[to]);
		value = negative ? __magnitude * -1.0 : __magnitude;
		return true;
	}

	/**
		Reads a number that starts at one place of the text, and gives the
		place after it or -1. A character that sets the direction of the text
		may stand before it.
	**/
	private function __match(i:Int, negativePattern:String):Int
	{
		if (__isDirection(i)) i++;
		var next = __matchNegative(i, negativePattern);
		return next < 0 ? __matchNumber(i) : next;
	}

	/**
		Reads a negative number that starts at one place of the text, and gives
		the place after it or -1.
	**/
	private function __matchNegative(i:Int, pattern:String):Int
	{
		if (i >= __codes.length) return -1;
		var opening = pattern.charAt(0);
		if (opening == "(" && __codes[i] == LEFT_PARENTHESIS || opening == "-" && __isMinus(__codes[i]))
		{
			i++;
			if (i < __codes.length && __isSpace(__codes[i])) i++;
		}
		else if (opening != "n")
		{
			return -1;
		}
		i = __matchNumber(i);
		if (i < 0) return -1;
		if (opening != "-")
		{
			if (i < __codes.length && __isSpace(__codes[i])) i++;
			if (i == __codes.length) return -1;
			if (opening == "(" ? __codes[i] != RIGHT_PARENTHESIS : !__isMinus(__codes[i])) return -1;
			i++;
		}
		// a product, not a negation, which Neko makes 0 - value and so loses -0
		value = __magnitude * -1.0;
		return i;
	}

	/**
		Reads a number without a sign that starts at one place of the text, and
		gives the place after it or -1. A character that sets the direction of
		the text may stand after it.
	**/
	private function __matchNumber(i:Int):Int
	{
		// products with a Float variable are Floats, where Neko would keep whole
		// numbers integers, whose arithmetic wraps at 32 bits
		var whole = 0 * __one;
		var fraction = 0 * __one;
		var scale = __one;
		var from = i;
		var digit;
		while (true)
		{
			digit = __digitAt(i);
			if (digit < 0 && i > from)
			{
				var next = __matchSeparator(__groupingSeparator, i);
				digit = __digitAt(next);
				if (digit >= 0) i = next;
			}
			if (digit < 0) break;
			whole = whole * 10 + digit;
			i++;
		}
		var next = __matchSeparator(__decimalSeparator, i);
		if (next > i && (i > from || __digitAt(next) >= 0))
		{
			i = next;
			while ((digit = __digitAt(i)) >= 0)
			{
				fraction = fraction * 10 + digit;
				scale *= 10;
				i++;
			}
		}
		if (i == from) return -1;
		if (__isDirection(i)) i++;
		__magnitude = whole + fraction / scale;
		value = __magnitude;
		return i;
	}

	/**
		The place after a separator at one place of the text, or that place if
		the separator is not there. Any space matches any other.
	**/
	private function __matchSeparator(separator:Array<Int>, i:Int):Int
	{
		if (i + separator.length > __codes.length) return i;
		for (j in 0...separator.length)
		{
			var code = __codes[i + j];
			if (code != separator[j] && !(__isSpace(code) && __isSpace(separator[j]))) return i;
		}
		return i + separator.length;
	}

	private function __digitAt(i:Int):Int
	{
		if (i >= __codes.length) return -1;
		var code = __codes[i];
		for (zero in ZEROS)
		{
			if (code >= zero && code < zero + 10) return code - zero;
		}
		var digit = code - __format.digitsType;
		return digit >= 0 && digit < 10 ? digit : -1;
	}

	/**
		Makes full width forms the characters they are forms of.
	**/
	private static function __fold(codes:Array<Int>):Array<Int>
	{
		for (i in 0...codes.length)
		{
			if (codes[i] >= 0xFF01 && codes[i] <= 0xFF5E) codes[i] -= 0xFEE0;
		}
		return codes;
	}

	private static function __isMinus(code:Int):Bool
	{
		return code == 0x2D || code == 0x2212 || code == 0xFE63;
	}

	private static function __isSign(code:Int):Bool
	{
		return __isMinus(code) || code == LEFT_PARENTHESIS || code == RIGHT_PARENTHESIS;
	}

	private static function __isSpace(code:Int):Bool
	{
		return code == 0x20 || code == 0xA0 || code == 0x202F || code == 0x3000;
	}

	private function __isDirection(i:Int):Bool
	{
		return i < __codes.length && __codes[i] >= 0x202A && __codes[i] <= 0x202D;
	}

	private static function __isBlank(code:Int):Bool
	{
		return __isSpace(code) || code == 0x1680 || code == 0x180E || (code >= 0x2000 && code <= 0x200A) || code == 0x205F;
	}
}
#end
