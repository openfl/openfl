package openfl.text;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.utils.Assets;
import openfl.utils.ByteArray;
import openfl.utils.Future;
import openfl.text._internal.TextEngine;
#if (lime < "8.4.0")
import openfl.text._internal.TextUnicode;
#end
#if lime
import lime.text.Font as LimeFont;
#end

/**
	The Font class is used to manage embedded fonts in SWF files. Embedded
	fonts are represented as a subclass of the Font class. The Font class is
	currently useful only to find out information about embedded fonts; you
	cannot alter a font by using this class. You cannot use the Font class to
	load external fonts, or to create an instance of a Font object by itself.
	Use the Font class as an abstract base class.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text._internal.TextEngine)
class Font #if lime extends LimeFont #end
{
	/**
		The name of an embedded font.
	**/
	public var fontName(get, set):String;

	/**
		The style of the font. This value can be any of the values defined in the
		FontStyle class.
	**/
	public var fontStyle:FontStyle;

	/**
		The type of the font. This value can be any of the constants defined in
		the FontType class.
	**/
	public var fontType:FontType;

	@:noCompletion private static var __fontByName:Map<String, Font> = new Map();
	@:noCompletion private static var __registeredFonts:Array<Font> = new Array();
	@:noCompletion private static var __supportedFontFileExtensions:Array<String> = ["ttf", "otf", "ttc", "otc"];

	@:noCompletion private var __embedded:Bool;
	@:noCompletion private var __initialized:Bool;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(Font.prototype, "fontName", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontName (); }"),
			set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontName (v); }")
		});
	}
	#end

	public function new(name:String = null)
	{
		#if lime
		super(name);
		#end

		__embedded = false;
	}

	/**
		Specifies whether to provide a list of the currently available embedded
		fonts.

		@param enumerateDeviceFonts Indicates whether you want to limit the list
									to only the currently available embedded
									fonts. If this is set to `true`
									then a list of all fonts, both device fonts
									and embedded fonts, is returned. If this is
									set to `false` then only a list of
									embedded fonts is returned.
		@return A list of available fonts as an array of Font objects.
	**/
	public static function enumerateFonts(enumerateDeviceFonts:Bool = false):Array<Font>
	{
		// The others are of the system, and were opened to draw text
		var fonts = [for (font in __registeredFonts) if (font.__embedded) font];

		#if (lime && native)
		if (enumerateDeviceFonts)
		{
			TextEngine.initializeDefaultFonts();
			var _allFonts = __registeredFonts.copy();
			if (sys.FileSystem.exists(lime.system.System.fontsDirectory))
			{
				var files = sys.FileSystem.readDirectory(lime.system.System.fontsDirectory);
				for (file in files)
				{
					var ext = haxe.io.Path.extension(file.toLowerCase());
					if (__supportedFontFileExtensions.indexOf(ext) != -1)
					{
						__addDeviceFonts(lime.system.System.fontsDirectory + file, _allFonts);
					}
				}
			}

			// Automatically installed fonts are stored per user basis in an alternative location found
			// in the local appData path on Windows. In this case, we check if the path exists and add these
			// device fonts to the array.
			#if windows
			var alternateFontsDirectory = '${Sys.getEnv("LocalAppData")}\\Microsoft\\Windows\\Fonts';
			if (sys.FileSystem.exists(alternateFontsDirectory))
			{
				var files = sys.FileSystem.readDirectory(alternateFontsDirectory);
				for (file in files)
				{
					var ext = haxe.io.Path.extension(file.toLowerCase());
					if (__supportedFontFileExtensions.indexOf(ext) != -1)
					{
						__addDeviceFonts(alternateFontsDirectory + "\\" + file, _allFonts);
					}
				}
			}
			#elseif mac
			var alternateFontsDirectory = '${lime.system.System.userDirectory}/Library/Fonts';
			if (sys.FileSystem.exists(alternateFontsDirectory))
			{
				var files = sys.FileSystem.readDirectory(alternateFontsDirectory);
				for (file in files)
				{
					var ext = haxe.io.Path.extension(file.toLowerCase());
					if (__supportedFontFileExtensions.indexOf(ext) != -1)
					{
						__addDeviceFonts(alternateFontsDirectory + "/" + file, _allFonts);
					}
				}
			}
			#elseif linux
			var alternateFontsDirectory = '${lime.system.System.userDirectory}/.local/share/fonts';
			__enumerateDeviceFontsRecursive(alternateFontsDirectory, _allFonts);
			#end

			// A font that was opened before is among the files as well
			var names = new Map<String, Bool>();
			for (font in _allFonts)
			{
				var name = font.fontName + "|" + font.fontStyle;
				if (font.__embedded || names.exists(name)) continue;
				names.set(name, true);
				fonts.push(font);
			}
		}
		#end

		return fonts;
	}

	/**
		Creates a new Font from bytes (a haxe.io.Bytes or openfl.utils.ByteArray)
		synchronously. This means that the Font will be returned immediately (if
		supported).

		@param	bytes	A haxe.io.Bytes or openfl.utils.ByteArray instance
		@returns	A new Font if successful, or `null` if unsuccessful
	**/
	public static function fromBytes(bytes:ByteArray):Font
	{
		var font = new Font();
		#if lime
		font.__fromBytes(bytes);
		#end

		#if lime_cffi
		return (font.src != null) ? font : null;
		#else
		return font;
		#end
	}

	/**
		Creates a new Font from a file path synchronously. This means that the
		Font will be returned immediately (if supported).

		@param	path	A local file path containing a font
		@returns	A new Font if successful, or `null` if unsuccessful
	**/
	public static function fromFile(path:String):Font
	{
		if (path == null) return null;

		var font = new Font();
		#if lime
		font.__fromFile(path);
		#end

		#if lime_cffi
		return (font.src != null) ? font : null;
		#else
		return font;
		#end
	}

	/**
		Specifies whether a provided string can be displayed using the
		currently assigned font.

		In Flash Player and AIR, it is `false` for a font of type
		`FontType.DEVICE`. A browser does not tell which letters a font has, so
		that on HTML5 it is `true` for every font that has a name.

		@param str The string to test against the current font.
		@return A value of `true` if the specified string can be fully
				displayed using this font.
		@throws TypeError The string is `null` (#2007).
	**/
	public function hasGlyphs(str:String):Bool
	{
		if (str == null) throw new TypeError("Error #2007: Parameter string must be non-null.", 2007);

		#if (lime_cffi && !macro)
		if (src == null && !__initialize()) return false;

		#if (lime < "8.4.0")
		// Some characters stop Lime before 8.4, and 8.1.3 never comes back from them. What it can't read counts as missing
		var units = TextUnicode.getUnits(str), count = 0, i = 0;
		while (i < units.length)
		{
			var codePoint = TextUnicode.getCodePoint(units, i);
			if (!__isReadByLime(codePoint)) return false;
			i += codePoint > 0xFFFF ? 2 : 1;
			count++;
		}

		var glyphs = getGlyphs(TextUnicode.getString(units, 0, units.length));
		return glyphs != null && glyphs.length == count && glyphs.indexOf(0) == -1;
		#else
		var glyphs = getGlyphs(str);
		return glyphs != null && glyphs.indexOf(0) == -1;
		#end
		#else
		return fontName != null;
		#end
	}

	#if (lime_cffi && !macro && lime < "8.4.0")
	// Its reader of UTF-8 refuses the characters that begin with the bytes E0, ED, F0 and F4
	@:noCompletion private static function __isReadByLime(codePoint:Int):Bool
	{
		return codePoint < 0x800
			|| (codePoint >= 0x1000 && codePoint < 0xD000)
			|| (codePoint >= 0xE000 && codePoint < 0x10000)
			|| (codePoint >= 0x40000 && codePoint < 0x100000);
	}
	#end

	/**
		Creates a new Font from haxe.io.Bytes or openfl.utils.ByteArray data
		asynchronously. The font decoding will occur in the background.
		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	bytes	A haxe.io.Bytes or openfl.utils.ByteArray instance
		@returns	A Future Font
	**/
	public static function loadFromBytes(bytes:ByteArray):Future<Font>
	{
		#if lime
		return LimeFont.loadFromBytes(bytes).then(function(limeFont)
		{
			var font = new Font();
			font.__fromLimeFont(limeFont);

			return Future.withValue(font);
		});
		#else
		return cast Future.withError("Cannot load font from bytes");
		#end
	}

	/**
		Creates a new Font from a file path or web address asynchronously. The file
		load and font decoding will occur in the background.
		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	path	A local file path or web address containing a font
		@returns	A Future Font
	**/
	public static function loadFromFile(path:String):Future<Font>
	{
		#if lime
		return LimeFont.loadFromFile(path).then(function(limeFont)
		{
			var font = new Font();
			font.__fromLimeFont(limeFont);

			return Future.withValue(font);
		});
		#else
		return cast Future.withError("Cannot load font from file");
		#end
	}

	/**
		Creates a new Font from a font name asynchronously. This feature should work
		for embedded CSS fonts on the HTML5 target, but is not implemented for
		registered OS fonts on native targets currently. The file
		load and font decoding will occur in the background.
		Progress, completion and error callbacks will be dispatched in the current
		thread using callbacks attached to a returned Future object.

		@param	path	A font name
		@returns	A Future Font
	**/
	public static function loadFromName(path:String):Future<Font>
	{
		#if lime
		return LimeFont.loadFromName(path).then(function(limeFont)
		{
			var font = new Font();
			font.__fromLimeFont(limeFont);

			return Future.withValue(font);
		});
		#else
		return cast Future.withError("Cannot load font from name");
		#end
	}

	/**
		Registers a font in the global font list. The class of a font that is
		registered already is not registered again.

		@param	font	The class of a font, or a font
		@throws	TypeError	The font is `null` (#2007).
		@throws	ArgumentError	It is something else than a font (#1508).
	**/
	public static function registerFont(font:Dynamic):Void
	{
		if (font == null) throw new TypeError("Error #2007: Parameter font must be non-null.", 2007);

		var instance:Font = null;

		if (Type.getClass(font) == null)
		{
			for (registeredFont in __registeredFonts)
			{
				if (registeredFont.__embedded && Type.getClass(registeredFont) == font) return;
			}

			instance = __asFont(Type.createInstance(font, []));
		}
		else
		{
			instance = __asFont(font);
		}

		if (instance == null)
		{
			throw new ArgumentError("Error #1508: The value specified for argument font is invalid.", 1508);
		}

		instance.__embedded = true;
		instance.fontType = EMBEDDED;
		if (__registeredFonts.indexOf(instance) == -1) __registeredFonts.push(instance);
		if (instance.fontName != null) __fontByName[instance.fontName] = instance;
	}

	@:noCompletion private static function __asFont(value:Dynamic):Font
	{
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (value, Font) ? cast value : null;
	}

	#if lime
	@:noCompletion private function __fromLimeFont(font:LimeFont):Void
	{
		__copyFrom(font);
	}

	@:noCompletion override private function __copyFrom(font:LimeFont):Void
	{
		super.__copyFrom(font);
		__initializeFontStyleAndType();
	}

	@:noCompletion override private function __initializeSource():Void
	{
		super.__initializeSource();
		__initializeFontStyleAndType();
	}
	#end

	#if (lime && native)
	// Adds the font of a file, or all fonts of a collection, such as MS Gothic and MS PGothic in one file
	@:noCompletion private static function __addDeviceFonts(path:String, fonts:Array<Font>):Void
	{
		var font = fromFile(path);
		var index = 0;

		while (font != null)
		{
			fonts.push(font);
			font = null;

			#if (lime >= "8.4.0")
			if (StringTools.endsWith(path.toLowerCase(), "c"))
			{
				var next = LimeFont.fromFile(path, ++index);
				if (next != null)
				{
					font = new Font();
					font.__fromLimeFont(next);
				}
			}
			#end
		}
	}
	#end

	#if (lime && native)
	@:noCompletion private static function __enumerateDeviceFontsRecursive(directory:String, _allFonts:Array<Font>):Void
	{
		#if windows
		var separator = "\\";
		#else
		var separator = "/";
		#end
		var pathsToSearch:Array<String> = [directory];
		while (pathsToSearch.length > 0)
		{
			var pathToSearch = pathsToSearch.shift();
			if (sys.FileSystem.exists(pathToSearch) && sys.FileSystem.isDirectory(pathToSearch))
			{
				var files = sys.FileSystem.readDirectory(pathToSearch);
				for (file in files)
				{
					var filePath = pathToSearch + separator + file;
					if (sys.FileSystem.isDirectory(filePath))
					{
						pathsToSearch.push(filePath);
						continue;
					}
					var ext = haxe.io.Path.extension(file.toLowerCase());
					if (__supportedFontFileExtensions.indexOf(ext) != -1)
					{
						__addDeviceFonts(filePath, _allFonts);
					}
				}
			}
		}
	}
	#end

	@:noCompletion private function __initialize():Bool
	{
		#if native
		if (!__initialized)
		{
			if (src != null)
			{
				// TODO: How does src get defined without being initialized in Lime?
				if (unitsPerEM == 0) __initializeSource();
				__initialized = true;
			}
			else if (src == null && __fontID != null && Assets.isLocal(__fontID))
			{
				__fromBytes(Assets.getBytes(__fontID));
				__initialized = true;
			}
		}
		#end

		return __initialized;
	}

	#if lime
	@:noCompletion private function __initializeFontStyleAndType():Void
	{
		#if (lime >= "8.4.0")
		if (isBold && isItalic)
		{
			fontStyle = BOLD_ITALIC;
		}
		else if (isBold)
		{
			fontStyle = BOLD;
		}
		else if (isItalic)
		{
			fontStyle = ITALIC;
		}
		else
		{
			fontStyle = REGULAR;
		}
		#end
		fontType = __embedded ? EMBEDDED : DEVICE;
	}
	#end

	// Get & Set Methods
	@:noCompletion private inline function get_fontName():String
	{
		#if lime
		return name;
		#else
		return null;
		#end
	}

	@:noCompletion private inline function set_fontName(value:String):String
	{
		#if lime
		return name = value;
		#else
		return value;
		#end
	}
}
#else
typedef Font = flash.text.Font;
#end
