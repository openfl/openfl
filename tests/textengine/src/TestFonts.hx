package;

#if !flash
import openfl.text.Font;

/**
	The fonts in OpenFL's assets folder, for tests. In a browser the page has to have them
	already.
**/
@:access(openfl.text.Font)
class TestFonts
{
	public static inline var SERIF:String = "Noto Serif";

	private static var fonts:Array<Font>;

	public static function register():Void
	{
		fonts = Font.__registeredFonts.copy();
		Font.registerFont(NotoSerif);
	}

	public static function restore():Void
	{
		Font.__registeredFonts = fonts;
	}
}

#if (js && html5)
private class NotoSerif extends Font
{
	public function new()
	{
		super("Noto Serif");
		// what Lime writes into the class of a font for a browser
		ascender = 1068;
		descender = -292;
		unitsPerEM = 1000;
		underlinePosition = -100;
		underlineThickness = 50;
	}
}
#else
@:font("../assets/fonts/NotoSerif-Regular.ttf")
private class NotoSerif extends Font {}
#end
#end
