package openfl.globalization._internal;

#if !flash
import openfl.globalization.LastOperationStatus;

/**
	How a locale writes numbers, and the writing itself, for NumberFormatter
	and CurrencyFormatter.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class NumberText
{
	/**
		Flash can write a number with this many digits after the decimal
		separator. It works on the text `%.9f` gives, whatever is asked for.
	**/
	private static inline var FRACTION_DIGITS:Int = 9;

	private static var DIGIT:EReg = ~/[0-9]/;
	private static var GROUPING_PATTERN:EReg = ~/^([1-9](;[1-9])*(;\*)?|\*)$/;

	/**
		Four sizes or more are too many for Flash if the last does not repeat.
	**/
	private static var TOO_MANY_SIZES:EReg = ~/^([1-9];){3}.*[1-9]$/;

	private static var __one:Float = 1.0;

	/**
		The formats of a negative number, where `n` stands for the digits.
	**/
	private static var NEGATIVE_NUMBERS:Array<String> = ["(n)", "-n", "- n", "n-", "n -"];

	/**
		The formats of an amount of money below zero, where `$` stands for the
		currency.
	**/
	private static var NEGATIVE_AMOUNTS:Array<String> = [
		"($n)", "-$n", "$-n", "$n-", "(n$)", "-n$", "n-$", "n$-", "-n $", "-$ n", "n $-", "$ n-", "$ -n", "n- $", "($ n)", "(n $)"
	];

	private static var POSITIVE_AMOUNTS:Array<String> = ["$n", "n$", "$ n", "n $"];

	/**
		The currency that amounts are in, or `null` for numbers alone.
	**/
	public var currencyISOCode:String;

	public var currencySymbol:String;

	/**
		The place of the format of negative numbers in its list.
	**/
	public var negativeFormat:Int = 1;

	/**
		The place of the format of other amounts in its list.
	**/
	public var positiveFormat:Int = 0;

	public var decimalSeparator(default, null):String = ".";
	public var digitsType(default, null):Int = 0x30;
	public var fractionalDigits(default, null):Int = 2;
	public var groupingPattern(default, null):String = "3;*";
	public var groupingSeparator(default, null):String = ",";
	public var leadingZero:Bool = true;
	public var trailingZeros:Bool = true;
	public var useGrouping:Bool = true;

	/**
		The formatter's `lastOperationStatus`.
	**/
	public var status:LastOperationStatus = NO_ERROR;

	public function new() {}

	#if (js && html5)
	/**
		Uses the format with a pattern. One that is not in the list leaves the
		format as it is.
	**/
	public function setPatterns(negative:String, positive:String):Void
	{
		setNegativeFormat(__getNegativePatterns().indexOf(negative));
		setPositiveFormat(POSITIVE_AMOUNTS.indexOf(positive));
	}
	#end

	public function setDecimalSeparator(value:String):Void
	{
		var length = CodePoints.lengthOf(value);
		if (__check(length > 0 && length <= 3)) decimalSeparator = value;
	}

	public function setDigitsType(value:Int):Void
	{
		if (__check(value >= 0)) digitsType = value;
	}

	public function setFractionalDigits(value:Int):Void
	{
		// AIR keeps 16 bits of it, so that a large number can become one below 0, or a small one
		if (__check(value >= 0)) fractionalDigits = (value & 0x7FFF) - (value & 0x8000);
	}

	public function setGroupingPattern(value:String):Void
	{
		if (__check(value.length <= 9 && GROUPING_PATTERN.match(value))) groupingPattern = value;
	}

	public function setGroupingSeparator(value:String):Void
	{
		if (__check(CodePoints.lengthOf(value) <= 3)) groupingSeparator = value;
	}

	public function setNegativeFormat(value:Int):Void
	{
		if (__checkFormat(value, __getNegativePatterns().length)) negativeFormat = value;
	}

	public function setPositiveFormat(value:Int):Void
	{
		if (__checkFormat(value, POSITIVE_AMOUNTS.length)) positiveFormat = value;
	}

	public function getNegativePattern():String
	{
		return __getNegativePatterns()[negativeFormat];
	}

	public function getPositivePattern():String
	{
		return POSITIVE_AMOUNTS[positiveFormat];
	}

	private function __check(isValid:Bool):Bool
	{
		status = isValid ? NO_ERROR : ILLEGAL_ARGUMENT_ERROR;
		return isValid;
	}

	private function __checkFormat(value:Int, count:Int):Bool
	{
		status = value < 0 ? ILLEGAL_ARGUMENT_ERROR : value >= count ? INVALID_ATTR_VALUE : NO_ERROR;
		return value >= 0 && value < count;
	}

	private function __getNegativePatterns():Array<String>
	{
		return currencyISOCode == null ? NEGATIVE_NUMBERS : NEGATIVE_AMOUNTS;
	}

	/**
		Writes a number, or an amount in a currency given by its ISO code or
		its symbol.
	**/
	public function format(value:Float, currency:String = ""):String
	{
		// Flash leaves the status as it was for this value alone
		if (Math.isNaN(value)) return "NaN";
		status = NO_ERROR;
		if (!Math.isFinite(value)) return (value < 0 ? "-" : "") + CodePoints.toString(0x221E);

		var digits = __getDigits(value);
		if (fractionalDigits < 0
			|| fractionalDigits > FRACTION_DIGITS
			|| (useGrouping && TOO_MANY_SIZES.match(groupingPattern))
			|| DIGIT.match(decimalSeparator + groupingSeparator + currency))
		{
			status = ILLEGAL_ARGUMENT_ERROR;
			var point = digits.length - FRACTION_DIGITS;
			var sign = value < 0 || (value == 0 && 1 / value < 0) ? "-" : "";
			return sign + digits.slice(0, point).join("") + "." + digits.slice(point).join("");
		}

		var dropped = FRACTION_DIGITS - fractionalDigits;
		if (dropped > 0)
		{
			var first = digits[digits.length - dropped];
			digits.splice(digits.length - dropped, dropped);
			if (first >= 5) __increment(digits);
		}

		var isZero = true;
		for (digit in digits)
		{
			if (digit != 0) isZero = false;
		}

		var text = "";
		var pattern = value < 0 && !isZero ? getNegativePattern() : getPositivePattern();
		for (i in 0...pattern.length)
		{
			text += switch (pattern.charAt(i))
			{
				case "n": __writeDigits(digits);
				case "$": currency;
				case character: character;
			}
		}
		return text;
	}

	/**
		The decimal digits of a number without its sign, the last nine of them
		after the decimal point. The ninth is rounded half up on the number's
		exact value, as `%.9f` is in Flash.
	**/
	private static function __getDigits(value:Float):Array<Int>
	{
		// a product with a Float variable is a Float, where Neko would keep a
		// whole number an integer, whose arithmetic wraps at 32 bits
		var magnitude = Math.abs(value * __one);
		var whole = Math.ffloor(magnitude);
		var fraction = magnitude - whole;
		var digits:Array<Int> = [];

		// the whole part, 16 bits at a time, the lowest first
		var limbs:Array<Int> = [];
		while (whole > 0)
		{
			var next = Math.ffloor(whole / 65536);
			limbs.push(Std.int(whole - next * 65536));
			whole = next;
		}
		while (limbs.length > 0)
		{
			var rest = 0;
			var i = limbs.length;
			while (--i >= 0)
			{
				rest = (rest << 16) | limbs[i];
				limbs[i] = Std.int(rest / 10);
				rest %= 10;
			}
			digits.unshift(rest);
			if (limbs[limbs.length - 1] == 0) limbs.pop();
		}
		if (digits.length == 0) digits.push(0);

		// the fraction, the highest 16 bits first
		while (fraction > 0)
		{
			fraction *= 65536;
			var limb = Std.int(fraction);
			limbs.push(limb);
			fraction -= limb;
		}
		for (_ in 0...FRACTION_DIGITS)
		{
			var carry = 0;
			var i = limbs.length;
			while (--i >= 0)
			{
				carry += limbs[i] * 10;
				limbs[i] = carry & 0xFFFF;
				carry >>= 16;
			}
			digits.push(carry);
		}
		if (limbs.length > 0 && limbs[0] >= 0x8000) __increment(digits);
		return digits;
	}

	private static function __increment(digits:Array<Int>):Void
	{
		var i = digits.length;
		while (--i >= 0)
		{
			if (digits[i] < 9)
			{
				digits[i]++;
				return;
			}
			digits[i] = 0;
		}
		digits.unshift(1);
	}

	private function __writeDigits(digits:Array<Int>):String
	{
		var point = digits.length - fractionalDigits;
		var end = digits.length;
		while (!trailingZeros && end > point && digits[end - 1] == 0)
		{
			end--;
		}
		var separators = __getSeparators(point);
		var text = "";
		for (i in 0...end)
		{
			if (i == point) text += decimalSeparator;
			if (separators.indexOf(point - i) >= 0) text += groupingSeparator;
			// a zero before the decimal separator can go only if a digit is left
			if (i == 0 && point == 1 && digits[0] == 0 && !leadingZero && end > point) continue;
			text += CodePoints.toString(digitsType + digits[i]);
		}
		return text;
	}

	/**
		The places of the grouping separators in a number of `count` whole
		digits, each as the number of digits that follow it.
	**/
	private function __getSeparators(count:Int):Array<Int>
	{
		var separators:Array<Int> = [];
		if (!useGrouping) return separators;
		var place = 0;
		var size = 0;
		var repeats = false;
		var sizes = groupingPattern.split(";");
		while (sizes.length > 0 || repeats)
		{
			if (sizes.length > 0)
			{
				var next = sizes.shift();
				repeats = next == "*" && size > 0;
				if (next == "*") continue;
				size = Std.parseInt(next);
			}
			place += size;
			if (place >= count) break;
			separators.push(place);
		}
		return separators;
	}
}
#end
