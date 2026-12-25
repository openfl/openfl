package;

#if (haxe4 && !(flash || html5)) // Lime has no macros in HTML5, and starts threads in those of Haxe 3, which have none
import utest.Assert;
import utest.Test;

/**
	OpenFL's classes compile for macros too, as that of `ApplicationMain` and
	those of libraries use them. Shaders have none of the fields there that
	are made from their sources.
**/
class MacroTest extends Test
{
	public function test_classes_in_a_macro()
	{
		Assert.equals("openfl.display.Sprite,openfl.filters.BevelFilter,openfl.net.WebSocket", getNames());
	}

	macro private static function getNames()
	{
		var types:Array<Class<Dynamic>> = [openfl.display.Sprite, openfl.filters.BevelFilter, openfl.net.WebSocket];
		return macro $v{[for (type in types) Type.getClassName(type)].join(",")};
	}
}
#end
