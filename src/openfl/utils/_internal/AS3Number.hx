package openfl.utils._internal;

/**
	Reads and writes numbers as text the way ActionScript 3.0 does in Flash
	Player and AIR, with the same results on every target.

	Reading follows Flash's own algorithm, which is not always the nearest
	double: it multiplies or divides by a power of ten computed by repeated
	squaring, and rounds numbers of more than 15 digits through a big integer.
	So `1.7976931348623157e308` reads as `Infinity` and `1e300` reads one unit
	in the last place above the nearest double, as in AIR.

	Writing gives the shortest digits that read back as the same number
	(ECMA-262 section 9.8.1), with Flash's two departures: a number of `1e21`
	or more is cut to 15 significant digits without rounding
	(`Number.MAX_VALUE` is `1.79769313486231e+308`), and a denormal number is
	written with the digits that a full 53-bit significand at its exponent
	would need (`5e-324` is `4.9406564584124654e-324`).
**/
@:noCompletion class AS3Number
{
	// Flash builds its big integers in a buffer of 128 words, plus two
	@:noCompletion private static inline var MAX_WORDS:Int = 130;

	@:noCompletion private static var __one:Float = 1.0;
	@:noCompletion private static var __powersOfTen:Array<Float> = [
		1.0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22
	];

	/**
		Reads a number written as JSON writes one: an optional `-`, digits, an
		optional fraction and an optional exponent. The text is not checked.
	**/
	public static function parse(text:String):Float
	{
		var length = text.length;
		var index = 0;
		var negative = StringTools.fastCodeAt(text, 0) == "-".code;
		if (negative) index++;

		var start = index;
		var digitCount = 0;
		var fractionDigits = 0;
		var inFraction = false;
		while (index < length)
		{
			var c = StringTools.fastCodeAt(text, index);
			if (c == ".".code)
			{
				inFraction = true;
			}
			else if (c >= "0".code && c <= "9".code)
			{
				digitCount++;
				if (inFraction) fractionDigits++;
			}
			else
			{
				break;
			}
			index++;
		}
		var end = index;

		// Flash keeps the exponent in a 32-bit integer, which wraps
		var exponent = 0.0;
		if (index < length)
		{
			index++;
			var negativeExponent = false;
			var sign = StringTools.fastCodeAt(text, index);
			if (sign == "-".code)
			{
				negativeExponent = true;
				index++;
			}
			else if (sign == "+".code)
			{
				index++;
			}
			while (index < length)
			{
				exponent = __wrap(exponent * 10 + (StringTools.fastCodeAt(text, index) - "0".code));
				index++;
			}
			if (negativeExponent) exponent = __wrap(-exponent);
		}
		if (fractionDigits > 0) exponent = __wrap(exponent - fractionDigits);

		var result:Float;
		if (digitCount > 15)
		{
			var digits = new BigNatural();
			for (i in start...end)
			{
				var c = StringTools.fastCodeAt(text, i);
				if (c != ".".code)
				{
					digits.multiplySmall(10);
					digits.addSmall(c - "0".code);
				}
			}
			if (exponent > 0)
			{
				var power = __powerOfTen(exponent);
				// Flash turns an infinite power of ten into 1024 here
				var factor = power == Math.POSITIVE_INFINITY ? BigNatural.fromFloat(1024) : BigNatural.fromFloat(power);
				if (digits.words() + factor.words() > MAX_WORDS) return Math.NaN;
				digits = digits.multiply(factor);
				exponent = 0;
			}
			result = digits.toFloat();
		}
		else
		{
			result = 0.0;
			for (i in start...end)
			{
				var c = StringTools.fastCodeAt(text, i);
				if (c != ".".code) result = result * 10 + (c - "0".code);
			}
			if (exponent >= 0)
			{
				result *= __powerOfTen(exponent);
				exponent = 0;
			}
		}

		if (exponent < 0)
		{
			if (exponent < -307)
			{
				var difference = exponent + 307;
				result /= __powerOfTen(-difference);
				exponent = -307;
			}
			result /= __powerOfTen(-exponent);
		}

		// a product, not a negation, which Neko makes 0 - result and so loses -0
		return negative ? result * -1.0 : result;
	}

	/**
		Writes a number as ActionScript 3.0's `String()` and `JSON.stringify()`
		do.
	**/
	public static function toString(value:Float):String
	{
		if (Math.isNaN(value)) return "NaN";
		if (value == Math.POSITIVE_INFINITY) return "Infinity";
		if (value == Math.NEGATIVE_INFINITY) return "-Infinity";
		if (value == 0) return "0";
		// Neko keeps a whole number given as a Float an integer, whose arithmetic
		// wraps at 32 bits; a product with a Float variable is a Float
		value = value * __one;
		if (value < 0) return "-" + toString(-value);
		if (value < 1073741824 && value == Math.ffloor(value)) return Std.string(Std.int(value));

		// value = mantissa * 2^exponent with 2^52 <= mantissa < 2^53, a denormal
		// number taking a full significand as Flash's frexp() gives it
		var mantissa = value;
		var exponent = 0;
		while (mantissa >= 9007199254740992.0)
		{
			mantissa /= 2;
			exponent++;
		}
		while (mantissa < 4503599627370496.0)
		{
			mantissa *= 2;
			exponent--;
		}

		// Burger and Dybvig's free-format digits, as Flash's D2A generates them
		var even = mantissa % 2 == 0;
		var boundary = mantissa == 4503599627370496.0;
		var r = BigNatural.fromFloat(mantissa);
		var s:BigNatural;
		var high:BigNatural;
		var low:BigNatural;
		if (exponent >= 0)
		{
			if (!boundary)
			{
				r = r.shiftLeft(exponent + 1);
				s = BigNatural.fromFloat(2);
				high = BigNatural.fromFloat(1).shiftLeft(exponent);
				low = high.copy();
			}
			else
			{
				r = r.shiftLeft(exponent + 2);
				s = BigNatural.fromFloat(4);
				high = BigNatural.fromFloat(1).shiftLeft(exponent + 1);
				low = BigNatural.fromFloat(1).shiftLeft(exponent);
			}
		}
		else if (!boundary)
		{
			r = r.shiftLeft(1);
			s = BigNatural.fromFloat(1).shiftLeft(1 - exponent);
			high = BigNatural.fromFloat(1);
			low = BigNatural.fromFloat(1);
		}
		else
		{
			r = r.shiftLeft(2);
			s = BigNatural.fromFloat(1).shiftLeft(2 - exponent);
			high = BigNatural.fromFloat(2);
			low = BigNatural.fromFloat(1);
		}

		var decimalExponent = Math.ceil((exponent + 52) * 0.30102999566398119521373889472449 - 0.0000000001);
		if (decimalExponent >= 0)
		{
			s = s.multiply(BigNatural.powerOfTen(decimalExponent));
		}
		else
		{
			var scale = BigNatural.powerOfTen(-decimalExponent);
			r = r.multiply(scale);
			high = high.multiply(scale);
			low = low.multiply(scale);
		}
		if (__reachesHigh(r, high, s, even))
		{
			decimalExponent++;
		}
		else
		{
			r.multiplySmall(10);
			high.multiplySmall(10);
			low.multiplySmall(10);
		}

		var digits = new StringBuf();
		while (true)
		{
			var digit = 0;
			while (r.compare(s) >= 0)
			{
				r.subtract(s);
				digit++;
			}
			var withinLow = even ? r.compare(low) <= 0 : r.compare(low) < 0;
			var withinHigh = __reachesHigh(r, high, s, even);
			if (!withinLow && !withinHigh)
			{
				digits.addChar("0".code + digit);
				r.multiplySmall(10);
				high.multiplySmall(10);
				low.multiplySmall(10);
				continue;
			}
			if (withinLow && (!withinHigh || r.shiftLeft(1).compare(s) < 0))
			{
				digits.addChar("0".code + digit);
			}
			else
			{
				digits.addChar("0".code + digit + 1);
			}
			break;
		}

		// laid out as Flash's convertDoubleToString() lays it out
		var text = digits.toString();
		var point = decimalExponent - 1;
		if (point < 0 && point > -7)
		{
			return "0." + __zeros(-point - 1) + text;
		}
		if (point > 20)
		{
			// Flash writes at most 15 digits here, cut, not rounded
			return text.charAt(0) + (text.length > 1 ? "." + text.substr(1, 14) : "") + "e+" + point;
		}
		if (point >= 0)
		{
			if (text.length <= point + 1) return text + __zeros(point + 1 - text.length);
			return text.substr(0, point + 1) + "." + text.substr(point + 1);
		}
		return text.charAt(0) + (text.length > 1 ? "." + text.substr(1) : "") + "e" + point;
	}

	@:noCompletion private static function __powerOfTen(exponent:Float):Float
	{
		if (exponent > 0 && exponent < 23) return __powersOfTen[Std.int(exponent)];
		if (exponent == 0) return 1.0;

		// Flash's powInt(): square and multiply, rounding at each step
		var base = 10.0;
		var value = 1.0;
		while (exponent > 0)
		{
			if (exponent % 2 == 1) value *= base;
			exponent = Math.ffloor(exponent / 2);
			base *= base;
		}
		return value;
	}

	@:noCompletion private static function __reachesHigh(r:BigNatural, high:BigNatural, s:BigNatural, even:Bool):Bool
	{
		var compare = r.add(high).compare(s);
		return even ? compare >= 0 : compare > 0;
	}

	@:noCompletion private static function __wrap(value:Float):Float
	{
		var wrapped = value % 4294967296.0;
		if (wrapped < 0) wrapped += 4294967296.0;
		return wrapped >= 2147483648.0 ? wrapped - 4294967296.0 : wrapped;
	}

	@:noCompletion private static function __zeros(count:Int):String
	{
		var buffer = new StringBuf();
		for (i in 0...count)
		{
			buffer.addChar("0".code);
		}
		return buffer.toString();
	}
}

/**
	A whole number of any size, in limbs of 14 bits from the least
	significant, small enough that a limb times a limb stays within Neko's
	31-bit integers.
**/
@:noCompletion private class BigNatural
{
	private static inline var BITS:Int = 14;
	private static inline var BASE:Int = 16384;
	private static inline var MASK:Int = 16383;

	public var limbs:Array<Int>;

	public function new()
	{
		limbs = [];
	}

	public static function fromFloat(value:Float):BigNatural
	{
		var result = new BigNatural();
		while (value > 0)
		{
			var limb = value % BASE;
			result.limbs.push(Std.int(limb));
			value = (value - limb) / BASE;
		}
		return result;
	}

	public static function powerOfTen(exponent:Int):BigNatural
	{
		var result = fromFloat(1);
		for (i in 0...exponent)
		{
			result.multiplySmall(10);
		}
		return result;
	}

	public function add(other:BigNatural):BigNatural
	{
		var result = new BigNatural();
		var carry = 0;
		var count = limbs.length > other.limbs.length ? limbs.length : other.limbs.length;
		for (i in 0...count)
		{
			var sum = (i < limbs.length ? limbs[i] : 0) + (i < other.limbs.length ? other.limbs[i] : 0) + carry;
			result.limbs.push(sum & MASK);
			carry = sum >> BITS;
		}
		if (carry > 0) result.limbs.push(carry);
		return result;
	}

	public function addSmall(value:Int):Void
	{
		var i = 0;
		while (value > 0)
		{
			if (i == limbs.length) limbs.push(0);
			var sum = limbs[i] + value;
			limbs[i] = sum & MASK;
			value = sum >> BITS;
			i++;
		}
	}

	public function bitLength():Int
	{
		if (limbs.length == 0) return 0;
		var top = limbs[limbs.length - 1];
		var bits = 0;
		while (top > 0)
		{
			bits++;
			top >>= 1;
		}
		return (limbs.length - 1) * BITS + bits;
	}

	public function compare(other:BigNatural):Int
	{
		if (limbs.length != other.limbs.length) return limbs.length < other.limbs.length ? -1 : 1;
		var i = limbs.length - 1;
		while (i >= 0)
		{
			if (limbs[i] != other.limbs[i]) return limbs[i] < other.limbs[i] ? -1 : 1;
			i--;
		}
		return 0;
	}

	public function copy():BigNatural
	{
		var result = new BigNatural();
		result.limbs = limbs.copy();
		return result;
	}

	public function multiply(other:BigNatural):BigNatural
	{
		var result = new BigNatural();
		if (limbs.length == 0 || other.limbs.length == 0) return result;
		for (i in 0...limbs.length + other.limbs.length)
		{
			result.limbs.push(0);
		}
		for (i in 0...limbs.length)
		{
			var carry = 0;
			var a = limbs[i];
			for (j in 0...other.limbs.length)
			{
				var product = a * other.limbs[j] + result.limbs[i + j] + carry;
				result.limbs[i + j] = product & MASK;
				carry = product >> BITS;
			}
			var k = i + other.limbs.length;
			while (carry > 0)
			{
				var sum = result.limbs[k] + carry;
				result.limbs[k] = sum & MASK;
				carry = sum >> BITS;
				k++;
			}
		}
		result.__trim();
		return result;
	}

	public function multiplySmall(factor:Int):Void
	{
		var carry = 0;
		for (i in 0...limbs.length)
		{
			var product = limbs[i] * factor + carry;
			limbs[i] = product & MASK;
			carry = product >> BITS;
		}
		while (carry > 0)
		{
			limbs.push(carry & MASK);
			carry >>= BITS;
		}
	}

	public function shiftLeft(count:Int):BigNatural
	{
		var result = new BigNatural();
		var whole = Std.int(count / BITS);
		var part = count % BITS;
		for (i in 0...whole)
		{
			result.limbs.push(0);
		}
		var carry = 0;
		for (limb in limbs)
		{
			var shifted = (limb << part) | carry;
			result.limbs.push(shifted & MASK);
			carry = shifted >> BITS;
		}
		if (carry > 0) result.limbs.push(carry);
		result.__trim();
		return result;
	}

	public function subtract(other:BigNatural):Void
	{
		var borrow = 0;
		for (i in 0...limbs.length)
		{
			var difference = limbs[i] - (i < other.limbs.length ? other.limbs[i] : 0) - borrow;
			if (difference < 0)
			{
				difference += BASE;
				borrow = 1;
			}
			else
			{
				borrow = 0;
			}
			limbs[i] = difference;
		}
		__trim();
	}

	/**
		The nearest double as Flash's BigInteger::doubleValueOf() finds it: the
		top 53 bits rounded to even, except that the bits it looks at for a tie
		end with the 32-bit word below the one that holds the last kept bit.
	**/
	public function toFloat():Float
	{
		var length = bitLength();
		if (length <= 53)
		{
			var exact = 0.0;
			var i = length - 1;
			while (i >= 0)
			{
				exact = exact * 2 + (__bit(i) ? 1 : 0);
				i--;
			}
			return exact;
		}

		var mantissa = 0.0;
		var i = length - 1;
		while (i >= length - 53)
		{
			mantissa = mantissa * 2 + (__bit(i) ? 1 : 0);
			i--;
		}
		var last = length - 53;
		var halfway = __bit(last - 1);
		var lowest = Std.int(last / 32) * 32 - 32;
		var rest = false;
		i = last - 2;
		while (i >= lowest && i >= 0)
		{
			if (__bit(i))
			{
				rest = true;
				break;
			}
			i--;
		}
		if (halfway && (__bit(last) || rest)) mantissa += 1;

		var scale = 1.0;
		var base = 2.0;
		var power = last;
		while (power > 0)
		{
			if (power % 2 == 1) scale *= base;
			power >>= 1;
			base *= base;
		}
		return mantissa * scale;
	}

	public function words():Int
	{
		var length = bitLength();
		return length == 0 ? 1 : Std.int((length + 31) / 32);
	}

	private function __bit(index:Int):Bool
	{
		return ((limbs[Std.int(index / BITS)] >> (index % BITS)) & 1) == 1;
	}

	private function __trim():Void
	{
		while (limbs.length > 0 && limbs[limbs.length - 1] == 0)
		{
			limbs.pop();
		}
	}
}
