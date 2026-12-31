package scenes;

import openfl.text.Font;
#if (js && html5)
import openfl.utils.Assets;
#end

/**
	The font of all scenes with text, embedded.

	There is no comma in these: in the font that Haxe's compiler makes for AIR, a comma draws a line across the stage.
**/
class NotoSans
{
	private static var name:String;

	/**
		Registers the font the first time, and gives the name to use in a `TextFormat`.
	**/
	public static function getName():String
	{
		if (name == null)
		{
			#if (js && html5)
			// The page has loaded it, as project.xml says
			name = Assets.getFont("fonts/NotoSans-Regular.ttf").fontName;
			#else
			Font.registerFont(NotoSansData);
			name = new NotoSansData().fontName;
			#end
		}
		return name;
	}
}

#if !(js && html5)
@:font("../../../assets/fonts/NotoSans-Regular.ttf")
private class NotoSansData extends Font {}
#end
