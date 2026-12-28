package;

import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.geom.Rectangle;
import openfl.net.URLRequest;
import openfl.net.URLVariables;
import openfl.system.ApplicationDomain;
import openfl.Lib;
import utest.Assert;
import utest.Test;

class LibTest extends Test
{
	public function test_getDefinitionByName()
	{
		Assert.isNull(Lib.getDefinitionByName(null));
		Assert.isNull(Lib.getDefinitionByName("hello"));
		Assert.equals(String, Lib.getDefinitionByName("String"));
		Assert.isNull(Lib.getDefinitionByName("false"));
		Assert.isNull(Lib.getDefinitionByName("Bool"));
		Assert.isNull(Lib.getDefinitionByName("100"));
		#if !js
		Assert.equals(Int, Lib.getDefinitionByName("Int"));
		#else
		Assert.isNull(Lib.getDefinitionByName("Int"));
		#end
		Assert.isNull(Lib.getDefinitionByName("100.1"));
		#if !js
		Assert.equals(Float, Lib.getDefinitionByName("Float"));
		#else
		Assert.isNull(Lib.getDefinitionByName("Float"));
		#end

		Assert.isNull(Lib.getDefinitionByName("DisplayObject"));
		Assert.equals(DisplayObject, Lib.getDefinitionByName("openfl.display.DisplayObject"));
		Assert.isNull(Lib.getDefinitionByName("Rectangle"));
		Assert.equals(Rectangle, Lib.getDefinitionByName("openfl.geom.Rectangle"));
		Assert.equals(Sprite, Lib.getDefinitionByName("openfl.display.Sprite"));
		Assert.equals(Sprite, Lib.getDefinitionByName("flash.display.Sprite"));
		Assert.equals(Sprite, Lib.getDefinitionByName("flash.display::Sprite"));
		Assert.isNull(Lib.getDefinitionByName("flash.display.NoSprite"));
		Assert.isTrue(ApplicationDomain.currentDomain.hasDefinition("flash.display::Sprite"));
		Assert.isTrue(ApplicationDomain.currentDomain.getDefinition("flash.display::Sprite") == Sprite);
	}

	public function test_getQualifiedClassName()
	{
		Assert.isNull(Lib.getQualifiedClassName(null));
		Assert.equals("String", Lib.getQualifiedClassName("hello"));
		Assert.equals("String", Lib.getQualifiedClassName(String));
		#if !js
		Assert.equals("Bool", Lib.getQualifiedClassName(false));
		#else
		Assert.isNull(Lib.getQualifiedClassName(false));
		#end
		Assert.equals("Bool", Lib.getQualifiedClassName(Bool));
		#if !js
		Assert.equals("Int", Lib.getQualifiedClassName(100));
		#else
		Assert.isNull(Lib.getQualifiedClassName(100));
		#end
		Assert.equals("Int", Lib.getQualifiedClassName(Int));
		#if !js
		Assert.equals("Float", Lib.getQualifiedClassName(100.1));
		#else
		Assert.isNull(Lib.getQualifiedClassName(100.1));
		#end
		Assert.equals("Float", Lib.getQualifiedClassName(Float));

		var prefix = #if flash "flash." #else "openfl." #end;

		Assert.equals(prefix + "display.Sprite", Lib.getQualifiedClassName(new Sprite()));
		Assert.equals(prefix + "display.Sprite", Lib.getQualifiedClassName(Sprite));
		Assert.equals(prefix + "geom.Rectangle", Lib.getQualifiedClassName(new Rectangle()));
		Assert.equals(prefix + "geom.Rectangle", Lib.getQualifiedClassName(Rectangle));
		Assert.equals(prefix + "display.DisplayObject", Lib.getQualifiedClassName(DisplayObject));
	}

	public function test_getQualifiedSuperclassName()
	{
		Assert.isNull(Lib.getQualifiedSuperclassName(null));
		Assert.isNull(Lib.getQualifiedSuperclassName("hello"));
		Assert.isNull(Lib.getQualifiedSuperclassName(String));
		Assert.isNull(Lib.getQualifiedSuperclassName(false));
		Assert.isNull(Lib.getQualifiedSuperclassName(Bool));
		Assert.isNull(Lib.getQualifiedSuperclassName(100));
		Assert.isNull(Lib.getQualifiedSuperclassName(Int));

		var prefix = #if flash "flash." #else "openfl." #end;

		Assert.equals(prefix + "display.DisplayObjectContainer", Lib.getQualifiedSuperclassName(new Sprite()));
		Assert.equals(prefix + "display.DisplayObjectContainer", Lib.getQualifiedSuperclassName(Sprite));
		Assert.isNull(Lib.getQualifiedSuperclassName(new Rectangle()));
		Assert.isNull(Lib.getQualifiedSuperclassName(Rectangle));
		Assert.equals(prefix + "events.EventDispatcher", Lib.getQualifiedSuperclassName(DisplayObject));
	}

	public function test_encodeURIComponent()
	{
		Assert.equals("hello%20world", Lib.encodeURIComponent("hello world"));
		// The characters that stay are the same as in Flash and JavaScript
		Assert.equals("%20!%22%23%24%25%26'()*%2B%2C-.%2F09%3A%3B%3C%3D%3E%3F%40AZ%5B%5C%5D%5E_%60az%7B%7C%7D~",
			Lib.encodeURIComponent(" !\"#$%&'()*+,-./09:;<=>?@AZ[\\]^_`az{|}~"));
		Assert.equals("%C3%A9%E2%82%AC%09%0A", Lib.encodeURIComponent("\u00E9\u20AC\t\n"));
	}

	public function test_isXMLName()
	{
		// Expected values from AIR 32
		for (name in [
			"a", "_a", "A1", "a-b", "a.b", "xm", "xml", "XMLa", "\u00E9", "a\u00E9", "\u4E2D\u6587", "a\u00B7", "a\u0300", "\u0436", "\uD7A3", "\u0131"
		])
		{
			Assert.isTrue(Lib.isXMLName(name), name);
		}
		for (name in [
			null, "", "1a", "-a", ".a", "a:b", "a b", "*", "@a", "a*", "a\n", "\u00D7", "\u00F7", "a\u00D7", "\u0300", "\u00B7", "\u0132", "\uD7A4", "\uE000"
		])
		{
			Assert.isFalse(Lib.isXMLName(name), name);
		}
	}

	#if !flash
	// navigateToURL() opens the browser, so only the address is looked at. The data is what a URLLoader sends in Flash
	public function test_navigateToURL_address()
	{
		var request = new URLRequest("http://a.b/c");
		Assert.equals("http://a.b/c", @:privateAccess Lib.__getAddress(request));

		var variables:Dynamic = new URLVariables();
		request.data = variables;
		Assert.equals("http://a.b/c", @:privateAccess Lib.__getAddress(request));
		variables.a = "b c&d";
		Assert.equals("http://a.b/c?a=b%20c%26d", @:privateAccess Lib.__getAddress(request));
		variables.a = [1, 2];
		Assert.equals("http://a.b/c?a=1&a=2", @:privateAccess Lib.__getAddress(request));
		request.url = "http://a.b/c?d=e";
		Assert.equals("http://a.b/c?d=e&a=1&a=2", @:privateAccess Lib.__getAddress(request));
		Assert.equals("http://a.b/c?d=e", request.url);

		request.data = "f=g h&i=j";
		Assert.equals("http://a.b/c?d=e&f=g%20h&i=j", @:privateAccess Lib.__getAddress(request));
	}
	#end

	public function test_decodeURIComponent()
	{
		Assert.equals("hello world", Lib.decodeURIComponent("hello%20world"));
	}
}
