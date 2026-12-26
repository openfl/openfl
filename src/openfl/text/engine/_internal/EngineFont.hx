package openfl.text.engine._internal;

#if !flash
import openfl.geom.Rectangle;
import openfl.text.Font;
import openfl.text.FontStyle;
import openfl.text._internal.TextFace;
#if (js && html5)
import js.Browser;
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
#end

/**
	What the classes of this package ask of fonts.
**/
@:noCompletion
@:dox(hide)
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.Font)
@:access(openfl.text._internal.TextFace)
@:access(openfl.text.engine.FontDescription)
class EngineFont
{
	@:noCompletion private static var __device:Map<String, Bool> = new Map();

	/**
		The measures of a font at a size. For a font that is not found they are those that AIR
		32 gives then, which are of no font.
	**/
	public static function getMetrics(description:FontDescription, size:Float):FontMetrics
	{
		var face = find(description);
		if (face == null)
		{
			return new FontMetrics(new Rectangle(0, -0.678 * size, size, size), -0.237 * size, 0.05 * size, 0.075 * size, 0.05 * size, 0.075, 0.6, -0.35, 0.6,
				0.2 * size);
		}

		// AIR's em box is as wide as it is high
		var height = (face.ascent + face.descent) * size;
		return new FontMetrics(new Rectangle(0, -face.ascent * size, height, height), face.strikethroughOffset * size, face.strikethroughThickness * size,
			face.underlineOffset * size, face.underlineThickness * size, face.subscriptOffset, face.subscriptScale, face.superscriptOffset,
			face.superscriptScale, face.lineGap * size);
	}

	/**
		Whether the device has a font of this name. As in AIR 32, the style does not matter,
		since a bold or an italic face can be made from any other.
	**/
	public static function hasDevice(name:String):Bool
	{
		// AIR on Windows takes any font for the empty name, but none for its own names
		if (name == "") return true;
		if (name == "_sans" || name == "_serif" || name == "_typewriter") return false;

		var has = __device.get(name);
		if (has == null)
		{
			#if (js && html5)
			// a browser draws the fonts of the program too
			has = !__isRegistered(name) && __isDrawn(name);
			#else
			has = TextFace.__findSystem(name, false, false) != null;
			#end
			__device.set(name, has);
		}
		return has;
	}

	/**
		Whether the program has registered a font of this name with exactly this style.
	**/
	public static function hasEmbedded(name:String, bold:Bool, italic:Bool):Bool
	{
		if (name == null) return false;

		for (font in Font.__registeredFonts)
		{
			if (__getName(font, name) == null) continue;

			var isBold = font.fontStyle == BOLD || font.fontStyle == BOLD_ITALIC || font.fontName.indexOf(" Bold") > -1;
			var isItalic = font.fontStyle == ITALIC || font.fontStyle == BOLD_ITALIC || font.fontName.indexOf(" Italic") > -1;
			if (isBold == bold && isItalic == italic) return true;
		}
		return false;
	}

	/**
		The first font of the description that is found, or `null`.
	**/
	public static function find(description:FontDescription):TextFace
	{
		var bold = description.__fontWeight == FontWeight.BOLD;
		var italic = description.__fontPosture == FontPosture.ITALIC;

		for (name in description.__fontName.split(","))
		{
			name = StringTools.trim(name);
			var ownName = name;
			for (font in Font.__registeredFonts)
			{
				// TextFace takes the name as the program spells it, or the path of the font
				var found = __getName(font, name);
				if (found != null) ownName = found;
			}
			var embedded = TextFace.find(ownName, bold, italic, true);
			if (embedded != null) return embedded;
			if (description.__fontLookup == EMBEDDED_CFF) continue;

			var generic = name == "_sans" || name == "_serif" || name == "_typewriter";
			if (generic || (name != "" && hasDevice(name))) return TextFace.find(name, bold, italic, false);
		}
		return null;
	}

	/**
		The name of a font of the program, if it is this one but for the case, which AIR 32
		does not mind, or else `null`. A font has the name of its family or its full name, which
		ends with the style.
	**/
	@:noCompletion private static function __getName(font:Font, name:String):String
	{
		if (font == null || font.fontName == null || TextFace.__isOfSystem(font)) return null;

		name = name.toLowerCase();
		for (ownName in [font.fontName, TextFace.__getPlainName(font.fontName)])
		{
			if (ownName.toLowerCase() == name) return ownName;
		}
		return null;
	}

	#if (js && html5)
	/**
		Whether the browser draws text with this font: it is then not as wide as with the font
		that takes its place.
	**/
	@:noCompletion private static function __isDrawn(name:String):Bool
	{
		var canvas:CanvasElement = cast Browser.document.createElement("canvas");
		var context:CanvasRenderingContext2D = canvas.getContext("2d");
		var family = "'" + StringTools.replace(StringTools.replace(name, "\\", ""), "'", "") + "', ";

		for (other in ["monospace", "serif"])
		{
			context.font = "100px " + other;
			var width = context.measureText("mmmiiiWWW...").width;
			context.font = "100px " + family + other;
			if (context.measureText("mmmiiiWWW...").width != width) return true;
		}
		return false;
	}

	@:noCompletion private static function __isRegistered(name:String):Bool
	{
		for (font in Font.__registeredFonts)
		{
			if (__getName(font, name) != null) return true;
		}
		return false;
	}
	#end
}
#end
