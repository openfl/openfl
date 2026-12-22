package;

import openfl.globalization.NationalDigitsType;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 gives.
**/
class NationalDigitsTypeTest extends Test
{
	public function test_test()
	{
		var types:Array<Int> = [
			cast NationalDigitsType.ARABIC_INDIC, cast NationalDigitsType.BALINESE, cast NationalDigitsType.BENGALI, cast NationalDigitsType.CHAM,
			cast NationalDigitsType.DEVANAGARI, cast NationalDigitsType.EUROPEAN, cast NationalDigitsType.EXTENDED_ARABIC_INDIC,
			cast NationalDigitsType.FULL_WIDTH, cast NationalDigitsType.GUJARATI, cast NationalDigitsType.GURMUKHI, cast NationalDigitsType.KANNADA,
			cast NationalDigitsType.KAYAH_LI, cast NationalDigitsType.KHMER, cast NationalDigitsType.LAO, cast NationalDigitsType.LEPCHA,
			cast NationalDigitsType.LIMBU, cast NationalDigitsType.MALAYALAM, cast NationalDigitsType.MONGOLIAN, cast NationalDigitsType.MYANMAR,
			cast NationalDigitsType.MYANMAR_SHAN, cast NationalDigitsType.NEW_TAI_LUE, cast NationalDigitsType.NKO, cast NationalDigitsType.OL_CHIKI,
			cast NationalDigitsType.ORIYA, cast NationalDigitsType.OSMANYA, cast NationalDigitsType.SAURASHTRA, cast NationalDigitsType.SUNDANESE,
			cast NationalDigitsType.TAMIL, cast NationalDigitsType.TELUGU, cast NationalDigitsType.THAI, cast NationalDigitsType.TIBETAN,
			cast NationalDigitsType.VAI
		];
		Assert.equals("1632,6992,2534,43600,2406,48,1776,65296,2790,2662,3302,43264,6112,3792,7232,6470,3430,6160,4160,4240,6608,1984,7248,2918,66720,43216,7088,3046,3174,3664,3872,42528",
			types.join(","));
	}
}
