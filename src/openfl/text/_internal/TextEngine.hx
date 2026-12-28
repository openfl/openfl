package openfl.text._internal;

#if !flash
import haxe.io.Path;
import haxe.Timer;
import openfl.display3D._internal.GLTexture;
import openfl.utils._internal.Log;
import openfl.Vector;
import openfl.geom.Rectangle;
import openfl.text.AntiAliasType;
import openfl.text.Font;
import openfl.text.GridFitType;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
#if lime
import lime.graphics.cairo.CairoFontFace;
import lime.system.System;
#end
#if sys
import sys.io.Process;
#end
#if (js && html5)
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
import js.html.Element;
import js.Browser;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.Font)
@:access(openfl.text.TextField)
@:access(openfl.text.TextFormat)
@SuppressWarnings("checkstyle:FieldDocComment")
class TextEngine
{
	private static inline var GUTTER:Int = 2;

	/** What is drawn for the bullet of a paragraph, half of the indent before its first line. **/
	public static inline var BULLET:String = "\u2022";

	private static inline var BULLET_INDENT:Int = 36;
	private static inline var UTF8_TAB:Int = 9;
	private static inline var UTF8_ENDLINE:Int = 10;
	private static inline var UTF8_SPACE:Int = 32;
	private static inline var UTF8_HYPHEN:Int = 0x2D;
	private static var __defaultFonts:Map<String, DefaultFontSet>;
	#if (js && html5)
	private static var __context:CanvasRenderingContext2D;
	private static var __div:Element;
	#end

	public var antiAliasType:AntiAliasType;
	public var autoSize:TextFieldAutoSize;
	public var background:Bool;
	public var backgroundColor:Int;
	public var border:Bool;
	public var borderColor:Int;
	public var bottomScrollV(get, null):Int;
	public var bounds:Rectangle;
	/** The bullets of the paragraphs that have one. They are drawn beside the text and no part of it. **/
	public var bullets:Array<TextLayoutGroup>;
	public var caretIndex:Int;
	public var embedFonts:Bool;
	public var gridFitType:GridFitType;
	public var height:Float;
	public var layoutGroups:Vector<TextLayoutGroup>;
	public var lineAscents:Vector<Float>;
	public var lineBreaks:Vector<Int>;
	public var lineDescents:Vector<Float>;
	public var lineLeadings:Vector<Float>;
	public var lineHeights:Vector<Float>;
	public var lineWidths:Vector<Float>;
	public var maxChars:Int;
	public var maxScrollH(default, null):Int;
	public var maxScrollV(get, null):Int;
	public var multiline:Bool;
	public var numLines(default, null):Int;
	public var restrict(default, set):UTF8String;
	public var scrollH:Int;
	@:isVar public var scrollV(get, set):Int;
	public var selectable:Bool;
	public var sharpness:Float;
	public var text(default, set):UTF8String;
	public var textBounds:Rectangle;
	public var textHeight:Float;
	public var textFormatRanges:Vector<TextFormatRange>;
	public var textWidth:Float;
	public var type:TextFieldType;
	public var width:Float;
	public var wordWrap:Bool;

	private var textField:TextField;
	@:noCompletion private var __cursorTimer:Timer;
	@:noCompletion private var __hasFocus:Bool;
	@:noCompletion private var __isKeyDown:Bool;
	@:noCompletion private var __measuredHeight:Int;
	@:noCompletion private var __measuredWidth:Int;
	@:noCompletion private var __restrictRegexp:EReg;
	@:noCompletion private var __selectionStart:Int;
	#if !openfl_disable_text_measurement_cache
	@:noCompletion private var __shapeCache:ShapeCache;
	#end
	@:noCompletion private var __showCursor:Bool;
	@:noCompletion private var __textFormat:TextFormat;
	@:noCompletion private var __textLayout:TextLayout;
	@:noCompletion private var __texture:GLTexture;
	// @:noCompletion private var __tileData:Map<Tilesheet, Array<Float>>;
	// @:noCompletion private var __tileDataLength:Map<Tilesheet, Int>;
	// @:noCompletion private var __tilesheets:Map<Tilesheet, Bool>;
	// the width of the text with its indents and left margins, which textWidth leaves out
	@:noCompletion private var __textWidthWithIndents:Float;
	private var __useIntAdvances:Null<Bool>;
	private var __useLetterSpacing:Null<Bool>;

	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion @:dox(hide) public var __cairoFont:#if lime CairoFontFace #else Dynamic #end;
	@:noCompletion @:dox(hide) public var __font:Font;

	public function new(textField:TextField)
	{
		#if !openfl_disable_text_measurement_cache
		__shapeCache = new ShapeCache();
		#end
		this.textField = textField;

		width = 100;
		height = 100;
		text = "";

		bounds = new Rectangle(0, 0, 0, 0);
		textBounds = new Rectangle(0, 0, 0, 0);
		__textWidthWithIndents = 0;

		type = TextFieldType.DYNAMIC;
		autoSize = TextFieldAutoSize.NONE;
		embedFonts = false;
		selectable = true;
		borderColor = 0x000000;
		border = false;
		backgroundColor = 0xffffff;
		background = false;
		gridFitType = GridFitType.PIXEL;
		maxChars = 0;
		multiline = false;
		numLines = 1;
		sharpness = 0;
		scrollH = 0;
		scrollV = 1;
		wordWrap = false;

		lineAscents = new Vector();
		lineBreaks = new Vector();
		lineDescents = new Vector();
		lineLeadings = new Vector();
		lineHeights = new Vector();
		lineWidths = new Vector();
		layoutGroups = new Vector();
		bullets = [];
		textFormatRanges = new Vector();

		#if (js && html5)
		if (__context == null)
		{
			__context = (cast Browser.document.createElement("canvas") : CanvasElement).getContext("2d");
		}

		#if (js && html5 && openfl_measuretext_div)
		if (__div == null)
		{
			__div = cast Browser.document.createElement("div");
			__div.style.setProperty("pointer-events", "none", null);
			__div.style.setProperty("white-space", "nowrap", null);
			__div.style.position = "absolute";
			__div.style.top = "110%"; // position off-screen!
			Browser.document.body.appendChild(__div);
		}
		#end
		#end
	}

	private function createRestrictRegexp(restrict:String):EReg
	{
		var declinedRange = ~/\^([^\^]+)/gu;
		var declined = "";

		var accepting = false;
		var accepted = declinedRange.map(restrict, function(ereg)
		{
			if (accepting)
			{
				accepting = !accepting;
				return ereg.matched(1);
			}
			declined += ereg.matched(1);
			accepting = !accepting;
			return "";
		});

		var testRegexpParts:Array<String> = [];

		if (accepted.length > 0)
		{
			testRegexpParts.push('[^$accepted]');
		}

		if (declined.length > 0)
		{
			testRegexpParts.push('[$declined]');
		}

		return new EReg('(${testRegexpParts.join('|')})', "g");
	}

	#if (lime_cffi && !(js && html5))
	private static var __applicationFonts:Map<String, Font> = new Map();
	private static var __missingFontFiles:Map<String, Bool> = new Map();
	#end

	private static function findFont(name:String):Font
	{
		#if (js && html5)
		return Font.__fontByName.get(name);
		#elseif lime_cffi
		for (registeredFont in Font.__registeredFonts)
		{
			if (registeredFont == null) continue;

			if (registeredFont.fontName == name
				|| (registeredFont.__fontPath != null
					&& (registeredFont.__fontPath == name || registeredFont.__fontPathWithoutDirectory == name)))
			{
				if (registeredFont.__initialize())
				{
					return registeredFont;
				}
			}
		}

		#if lime_switch
		if (name != null && name.indexOf(":/") == -1) name = null;
		#end

		if (name != null && __applicationFonts.exists(name)) return __applicationFonts.get(name);

		// Try a name that is not a font file once, since each attempt starts FreeType again, and
		// text using that name is laid out and rendered often. A file may have been made since
		if (name != null
			&& __missingFontFiles.exists(name)
			&& #if sys (name.indexOf(".") == -1 || !sys.FileSystem.exists(name)) #else true #end)
		{
			return null;
		}

		var font = Font.fromFile(name);

		if (font == null && name != null && !Path.isAbsolute(name))
		{
			// A program is not always started from its own directory
			var directory = System.applicationDirectory;

			if (directory != null && directory != "")
			{
				font = Font.fromFile(Path.join([directory, name]));

				// Its own path is another than the name that text formats have
				if (font != null) __applicationFonts[name] = font;
			}
		}

		if (font != null)
		{
			Font.__registeredFonts.push(font);
			Font.__fontByName[font.fontName] = font;
			return font;
		}

		if (name != null) __missingFontFiles[name] = true;
		#end

		return null;
	}

	private static function findFontVariant(format:TextFormat):Font
	{
		var fontName = format.font;
		var bold = format.bold;
		var italic = format.italic;

		if (fontName == null) fontName = "_serif";
		var fontNamePrefix = StringTools.replace(StringTools.replace(fontName, " Normal", ""), " Regular", "");

		if (bold && italic && Font.__fontByName.exists(fontNamePrefix + " Bold Italic"))
		{
			return findFont(fontNamePrefix + " Bold Italic");
		}
		else if (bold && Font.__fontByName.exists(fontNamePrefix + " Bold"))
		{
			return findFont(fontNamePrefix + " Bold");
		}
		else if (italic && Font.__fontByName.exists(fontNamePrefix + " Italic"))
		{
			return findFont(fontNamePrefix + " Italic");
		}

		return findFont(fontName);
	}

	private function getBounds():Void
	{
		var padding = border ? 1 : 0;

		bounds.width = width + padding;
		bounds.height = height + padding;

		var x = width, y = height;

		var lastIndex = layoutGroups.length - 1;
		for (i in 0...layoutGroups.length)
		{
			var group = layoutGroups[i];
			if (i == lastIndex && group.startIndex == group.endIndex && type != INPUT)
			{
				// if the final group contains only a new line, skip it (unless type == INPUT)
				continue;
			}
			if (group.offsetX < x) x = group.offsetX;
			if (group.offsetY < y) y = group.offsetY;
		}

		for (group in bullets)
		{
			if (group.offsetX < x) x = group.offsetX;
		}

		if (x >= width) x = 2;
		if (y >= height) y = 2;

		#if (js && html5)
		var textHeight = textHeight * 1.185; // measurement isn't always accurate, add padding
		#end

		// don't add 4 to bounds.width and bounds.height here because the + 4
		// is already included from a previous calculation
		var textBoundsX = Math.max(x - 2, 0);
		var textBoundsY = Math.max(y - 2, 0);
		var textBoundsWidth = Math.max(Math.min(__textWidthWithIndents + 4, bounds.width - textBoundsX), 0);
		var textBoundsHeight = Math.max(Math.min(textHeight + 4, bounds.height - textBoundsY), 0);
		textBounds.setTo(textBoundsX, textBoundsY, textBoundsWidth, textBoundsHeight);
	}

	private static function initializeDefaultFonts():Void
	{
		if (__defaultFonts != null)
		{
			return;
		}

		__defaultFonts = new Map();

		#if lime_cffi
		var systemFontDirectory = System.fontsDirectory;

		function processFontList(list:Array<String>):Font
		{
			var font:Font = null;
			for (path in list)
			{
				font = findFont(path);
				if (font != null) break;
			}
			return font;
		}

		#if windows
		__defaultFonts.set("_sans",
			new DefaultFontSet(findFont(systemFontDirectory + "/arial.ttf"), findFont(systemFontDirectory + "/arialbd.ttf"),
				findFont(systemFontDirectory + "/ariali.ttf"), findFont(systemFontDirectory + "/arialbi.ttf")));

		__defaultFonts.set("_serif",
			new DefaultFontSet(findFont(systemFontDirectory + "/times.ttf"), findFont(systemFontDirectory + "/timesbd.ttf"),
				findFont(systemFontDirectory + "/timesi.ttf"), findFont(systemFontDirectory + "/timesbi.ttf")));

		__defaultFonts.set("_typewriter",
			new DefaultFontSet(findFont(systemFontDirectory + "/cour.ttf"), findFont(systemFontDirectory + "/courbd.ttf"),
				findFont(systemFontDirectory + "/couri.ttf"), findFont(systemFontDirectory + "/courbi.ttf")));
		#elseif (mac || ios || tvos)
		var sans = processFontList([
			systemFontDirectory + "/Arial.ttf",
			systemFontDirectory + "/Cache/Arial.ttf",
			systemFontDirectory + "/Core/Arial.ttf",
			systemFontDirectory + "/CoreAddition/Arial.ttf",
			systemFontDirectory + "/WebFonts/Arial.ttf",
			"/System/Library/Fonts/Supplemental/Arial.ttf",
			// tries to fall back to helvetica, if arial is missing
			systemFontDirectory + "/Helvetica.ttf",
			systemFontDirectory + "/Cache/Helvetica.ttf",
			systemFontDirectory + "/Core/Helvetica.ttf",
			systemFontDirectory + "/CoreAddition/Helvetica.ttf",
		]);

		var sansBold = processFontList([
			systemFontDirectory + "/CoreAddition/ArialBold.ttf",
			systemFontDirectory + "/WebFonts/ArialBold.ttf",
			"/System/Library/Fonts/Supplemental/Arial Bold.ttf"
		]);
		var sansItalic = processFontList([
			systemFontDirectory + "/CoreAddition/ArialItalic.ttf",
			systemFontDirectory + "/WebFonts/ArialItalic.ttf",
			"/System/Library/Fonts/Supplemental/Arial Italic.ttf"
		]);
		var sansBoldItalic = processFontList([
			systemFontDirectory + "/CoreAddition/ArialBoldItalic.ttf",
			systemFontDirectory + "/WebFonts/ArialBoldItalic.ttf",
			"/System/Library/Fonts/Supplemental/Arial Bold Italic.ttf"
		]);

		__defaultFonts.set("_sans", new DefaultFontSet(sans, sansBold, sansItalic, sansBoldItalic));

		var georgia = processFontList([
			systemFontDirectory + "/Georgia.ttf",
			systemFontDirectory + "/Cache/Georgia.ttf",
			systemFontDirectory + "/Core/Georgia.ttf",
			systemFontDirectory + "/CoreAddition/Georgia.ttf",
			"/System/Library/Fonts/Supplemental/Georgia.ttf",
		]);
		var georgiaBold = processFontList([
			systemFontDirectory + "/Core/GeorgiaBold.ttf",
			"/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
		]);
		var georgiaItalic = processFontList([
			systemFontDirectory + "/Core/GeorgiaItalic.ttf",
			"/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
		]);
		var georgiaBoldItalic = processFontList([
			systemFontDirectory + "/Core/GeorgiaBoldItalic.ttf",
			"/System/Library/Fonts/Supplemental/Georgia Bold Italic.ttf",
		]);

		var times = processFontList([
			systemFontDirectory + "/Times New Roman.ttf",
			systemFontDirectory + "/Cache/Times New Roman.ttf",
			systemFontDirectory + "/Core/Times New Roman.ttf",
			systemFontDirectory + "/Core/TimesNewRoman.ttf",
			systemFontDirectory + "/CoreAddition/Times New Roman.ttf",
			"/System/Library/Fonts/Supplemental/Times New Roman.ttf",
			// tries to fall back to times, if times new roman is missing
			systemFontDirectory + "/Times.ttf",
			systemFontDirectory + "/Cache/Times.ttf",
			systemFontDirectory + "/Core/Times.ttf",
			systemFontDirectory + "/CoreAddition/Times.ttf",
		]);
		var timesBold = processFontList([
			systemFontDirectory + "/Core/TimesNewRomanBold.ttf",
			"/System/Library/Fonts/Supplemental/Times New Roman Bold.ttf"
		]);
		var timesItalic = processFontList([
			systemFontDirectory + "/Core/TimesNewRomanItalic.ttf",
			"/System/Library/Fonts/Supplemental/Times New Roman Italic.ttf"
		]);
		var timesBoldItalic = processFontList([
			systemFontDirectory + "/Core/TimesNewRomanBoldItalic.ttf",
			"/System/Library/Fonts/Supplemental/Times New Roman Bold Italic.ttf"
		]);

		var serif = georgia;
		var serifBold = georgiaBold;
		var serifItalic = georgiaItalic;
		var serifBoldItalic = georgiaBoldItalic;
		// prefer georgia over times, but only if there is a full set of styles
		if (times != null && (serif == null || serifBold == null || serifItalic == null || serifBoldItalic == null))
		{
			serif = times;
			serifBold = timesBold;
			serifItalic = timesItalic;
			serifBoldItalic = timesBoldItalic;
		}

		__defaultFonts.set("_serif", new DefaultFontSet(serif, serifBold, serifItalic, serifBoldItalic));

		var typewriter = processFontList([
			systemFontDirectory + "/Courier New.ttf",
			systemFontDirectory + "/Courier.ttf",
			systemFontDirectory + "/Cache/Courier New.ttf",
			systemFontDirectory + "/Cache/Courier.ttf",
			systemFontDirectory + "/Core/Courier New.ttf",
			systemFontDirectory + "/Core/CourierNew.ttf",
			systemFontDirectory + "/Core/Courier.ttf",
			systemFontDirectory + "/CoreAddition/Courier New.ttf",
			systemFontDirectory + "/CoreAddition/Courier.ttf",
			"/System/Library/Fonts/Supplemental/Courier New.ttf"
		]);
		var typewriterBold = processFontList([
			systemFontDirectory + "/Core/CourierNewBold.ttf",
			"/System/Library/Fonts/Supplemental/Courier New Bold.ttf"
		]);
		var typewriterItalic = processFontList([
			systemFontDirectory + "/Core/CourierNewItalic.ttf",
			"/System/Library/Fonts/Supplemental/Courier New Italic.ttf"
		]);
		var typewriterBoldItalic = processFontList([
			systemFontDirectory + "/Core/CourierNewBoldItalic.ttf",
			"/System/Library/Fonts/Supplemental/Courier New Bold Italic.ttf"
		]);

		__defaultFonts.set("_typewriter", new DefaultFontSet(typewriter, typewriterBold, typewriterItalic, typewriterBoldItalic));
		#elseif linux
		// fontconfig may be missing, as in a small container: there are no default fonts then
		function findSystemFont(pattern:String):Font
		{
			var path:String = null;
			try
			{
				var process = new Process("fc-match", [pattern, "-f%{file}"]);
				path = process.stdout.readLine();
				process.close();
			}
			catch (e:Dynamic) {}
			return path != null ? findFont(path) : null;
		}

		__defaultFonts.set("_sans",
			new DefaultFontSet(findSystemFont("sans"), findSystemFont("sans:weight=bold"), findSystemFont("sans:slant=italic"),
				findSystemFont("sans:weight=bold:slant=italic")));

		__defaultFonts.set("_serif",
			new DefaultFontSet(findSystemFont("serif"), findSystemFont("serif:weight=bold"), findSystemFont("serif:slant=italic"),
				findSystemFont("serif:weight=bold:slant=italic")));

		__defaultFonts.set("_typewriter",
			new DefaultFontSet(findSystemFont("mono"), findSystemFont("mono:weight=bold"), findSystemFont("mono:slant=italic"),
				findSystemFont("mono:weight=bold:slant=italic")));
		#elseif android
		__defaultFonts.set("_sans", new DefaultFontSet(findFont(systemFontDirectory + "/DroidSans.ttf")));
		__defaultFonts.set("_serif", new DefaultFontSet(processFontList([
			systemFontDirectory + "/DroidSerif-Regular.ttf",
			systemFontDirectory + "/NotoSerif-Regular.ttf"
		])));
		__defaultFonts.set("_typewriter", new DefaultFontSet(findFont(systemFontDirectory + "/DroidSansMono.ttf")));
		#else
		__defaultFonts.set("_sans", new DefaultFontSet(findFont("Noto Sans Regular")));
		__defaultFonts.set("_serif", new DefaultFontSet(findFont("Noto Serif Regular")));
		__defaultFonts.set("_typewriter", new DefaultFontSet(findFont("Noto Mono")));
		#end
		#end
	}

	private static function getDefaultFont(name:String, bold:Bool, italic:Bool):Font
	{
		initializeDefaultFonts();

		var fontSet = __defaultFonts.get(name);
		if (fontSet == null) return null;

		return fontSet.getFont(bold, italic);
	}

	/**
		The height of the caret in the line of a group, which is that of the line without its leading
	**/
	public function getCaretHeight(group:TextLayoutGroup):Float
	{
		// The empty last line of a field that is not edited has no measurements
		if (group.lineIndex >= lineAscents.length) return group.ascent + group.descent;

		return lineAscents[group.lineIndex] + lineDescents[group.lineIndex];
	}

	public static function getFormatHeight(format:TextFormat):Float
	{
		var ascent:Float, descent:Float, leading:Int;

		#if (js && html5)
		var font = getFont(format);
		__context.font = font;
		#if openfl_measuretext_div
		__div.style.setProperty("font", font, null);
		#end
		#end

		var font = getFontInstance(format);

		if (format.__ascent != null)
		{
			ascent = format.size * format.__ascent;
			descent = format.size * format.__descent;
		}
		else if (#if lime font != null && font.unitsPerEM != 0 #else false #end)
		{
			#if lime
			ascent = (font.ascender / font.unitsPerEM) * format.size;
			descent = Math.abs((font.descender / font.unitsPerEM) * format.size);
			#else
			ascent = format.size;
			descent = format.size * 0.185;
			#end
		}
		else
		{
			ascent = format.size;
			descent = format.size * 0.185;
		}

		leading = format.leading;

		return ascent + descent + leading;
	}

	public static function getFont(format:TextFormat):String
	{
		var fontName = format.font;
		var bold = format.bold;
		var italic = format.italic;

		if (fontName == null) fontName = "_serif";
		var fontNamePrefix = StringTools.replace(StringTools.replace(fontName, " Normal", ""), " Regular", "");

		if (bold && italic && Font.__fontByName.exists(fontNamePrefix + " Bold Italic"))
		{
			fontName = fontNamePrefix + " Bold Italic";
			bold = false;
			italic = false;
		}
		else if (bold && Font.__fontByName.exists(fontNamePrefix + " Bold"))
		{
			fontName = fontNamePrefix + " Bold";
			bold = false;
		}
		else if (italic && Font.__fontByName.exists(fontNamePrefix + " Italic"))
		{
			fontName = fontNamePrefix + " Italic";
			italic = false;
		}
		else
		{
			// Prevent "extra" bold and italic fonts

			if (bold && (fontName.indexOf(" Bold ") > -1 || StringTools.endsWith(fontName, " Bold")))
			{
				bold = false;
			}

			if (italic && (fontName.indexOf(" Italic ") > -1 || StringTools.endsWith(fontName, " Italic")))
			{
				italic = false;
			}
		}

		var font = italic ? "italic " : "normal ";
		font += "normal ";
		font += bold ? "bold " : "normal ";
		font += format.size + "px";
		// font += "/" + (format.leading + format.size + 3) + "px ";
		font += "/" + (format.size + 3) + "px ";

		font += "" + switch (fontName)
		{
			case "_sans": "sans-serif";
			case "_serif": "serif";
			case "_typewriter": "monospace";
			default: "'" + ~/^[\s'"]+(.*)[\s'"]+$/.replace(fontName, '$1') + "'";
		}

		return font;
	}

	public static function getFontInstance(format:TextFormat):Font
	{
		#if (js && html5)
		return findFontVariant(format);
		#elseif lime_cffi
		var instance:Font = null;

		if (format != null && format.font != null)
		{
			switch (format.font)
			{
				case "_sans", "_serif", "_typewriter":
					instance = getDefaultFont(format.font, format.bold, format.italic);
					if (instance != null) return instance;
				default:
			}

			instance = findFontVariant(format);
			if (instance != null) return instance;

			// It may be the real name of one of the default fonts. They are looked up only now, as
			// that takes a while, and a program that has all its fonts doesn't need them
			if (__defaultFonts == null)
			{
				initializeDefaultFonts();

				instance = findFontVariant(format);
				if (instance != null) return instance;
			}
		}

		instance = getDefaultFont("_serif", format.bold, format.italic);
		if (instance != null) return instance;
		#end

		return null;
	}

	public function getLine(index:Int):String
	{
		if (index < 0 || index > lineBreaks.length + 1)
		{
			return null;
		}

		if (lineBreaks.length == 0)
		{
			return text;
		}
		else
		{
			return text.substring(index > 0 ? lineBreaks[index - 1] : 0, lineBreaks[index]);
		}
	}

	public function getLineBreaks():Void
	{
		lineBreaks.length = 0;

		var index = -1;

		var cr = -1, lf = -1;
		while (index < text.length)
		{
			lf = text.indexOf("\n", index + 1);
			cr = text.indexOf("\r", index + 1);

			index = if (cr == -1) lf; else if (lf == -1) cr; else if (cr < lf) cr; else lf;

			if (index > -1) lineBreaks.push(index);
			else
				break;
		}
	}

	public function getLineBreakIndex(startIndex:Int = 0):Int
	{
		for (lineBreak in lineBreaks)
		{
			if (lineBreak >= startIndex) return lineBreak;
		}

		return -1;
	}

	private function getLineMeasurements():Void
	{
		lineAscents.length = 0;
		lineDescents.length = 0;
		lineLeadings.length = 0;
		lineHeights.length = 0;
		lineWidths.length = 0;

		var currentLineAscent = 0.0;
		var currentLineDescent = 0.0;
		var currentLineLeading:Null<Int> = null;
		var currentLineHeight = 0.0;
		var currentLineWidth = 0.0;
		var currentTextHeight = 0.0;

		textWidth = 0;
		textHeight = 0;
		__textWidthWithIndents = 0;
		numLines = 1;
		maxScrollH = 0;
		var textWidthWithWhitespace = 0.0;
		var currentLineWidthWithIndents = 0.0;
		var currentLineWidthWithWhitespace = 0.0;

		var lastIndex = layoutGroups.length - 1;
		for (i in 0...layoutGroups.length)
		{
			var group = layoutGroups[i];

			if (i == lastIndex && group.startIndex == group.endIndex && type != INPUT)
			{
				// if the final group contains only a new line, skip it (unless type == INPUT)
				continue;
			}

			while (group.lineIndex > numLines - 1)
			{
				lineAscents.push(currentLineAscent);
				lineDescents.push(currentLineDescent);
				lineLeadings.push(currentLineLeading != null ? currentLineLeading : 0);
				lineHeights.push(currentLineHeight);
				lineWidths.push(currentLineWidthWithIndents);

				currentLineAscent = 0;
				currentLineDescent = 0;
				currentLineLeading = null;
				currentLineHeight = 0;
				currentLineWidth = 0;
				currentLineWidthWithIndents = 0;

				numLines++;
			}

			currentLineAscent = Math.max(currentLineAscent, group.ascent);
			currentLineDescent = Math.max(currentLineDescent, group.descent);

			if (currentLineLeading == null)
			{
				currentLineLeading = group.leading;
			}
			else
			{
				currentLineLeading = Std.int(Math.max(currentLineLeading, group.leading));
			}

			currentLineHeight = Math.max(currentLineHeight, group.height);
			currentLineWidth = group.width + group.offsetX - 2;
			if (group.format.leftMargin != null)
			{
				currentLineWidth -= group.format.leftMargin;
			}
			if (group.format.blockIndent != null)
			{
				currentLineWidth -= group.format.blockIndent;
			}
			if (group.format.bullet)
			{
				currentLineWidth -= BULLET_INDENT;
			}
			if (group.firstLineOfParagraph && group.format.indent != null)
			{
				currentLineWidth -= group.format.indent;
			}
			currentLineWidthWithIndents = group.width + group.offsetX - 2;

			// The right margin makes the field wider. It is no part of the width of the line, which
			// is aligned in the width that the margin leaves
			currentLineWidthWithWhitespace = currentLineWidthWithIndents;
			if (autoSize != NONE && group.format.rightMargin != null)
			{
				currentLineWidthWithWhitespace += group.format.rightMargin;
			}

			if (currentLineWidth > textWidth)
			{
				textWidth = currentLineWidth;
			}
			if (currentLineWidthWithIndents > __textWidthWithIndents)
			{
				__textWidthWithIndents = currentLineWidthWithIndents;
			}
			if (currentLineWidthWithWhitespace > textWidthWithWhitespace)
			{
				textWidthWithWhitespace = currentLineWidthWithWhitespace;
			}

			currentTextHeight = Math.ceil(group.offsetY - 2 + group.ascent + group.descent);

			if (currentTextHeight > textHeight)
			{
				textHeight = currentTextHeight;
			}
		}

		if (textHeight == 0 && textField != null && type == INPUT)
		{
			var currentFormat = textField.__textFormat;
			var ascent:Float;
			var descent:Float;
			var leading:Int;
			var heightValue:Int;

			var font = getFontInstance(currentFormat);

			if (currentFormat.__ascent != null)
			{
				ascent = currentFormat.size * currentFormat.__ascent;
				descent = currentFormat.size * currentFormat.__descent;
			}
			else if (#if lime font != null && font.unitsPerEM != 0 #else false #end)
			{
				#if lime
				ascent = (font.ascender / font.unitsPerEM) * currentFormat.size;
				descent = Math.abs((font.descender / font.unitsPerEM) * currentFormat.size);
				#else
				ascent = currentFormat.size;
				descent = currentFormat.size * 0.185;
				#end
			}
			else
			{
				ascent = currentFormat.size;
				descent = currentFormat.size * 0.185;
			}

			leading = currentFormat.leading;

			heightValue = Math.ceil(ascent + descent + leading);

			currentLineAscent = ascent;
			currentLineDescent = descent;
			currentLineLeading = leading;

			currentTextHeight = Math.ceil(ascent + descent);
			textHeight = currentTextHeight;
		}

		lineAscents.push(currentLineAscent);
		lineDescents.push(currentLineDescent);
		lineLeadings.push(currentLineLeading != null ? currentLineLeading : 0);
		lineHeights.push(currentLineHeight);
		lineWidths.push(currentLineWidthWithIndents);

		if (numLines == 1)
		{
			if (currentLineLeading > 0)
			{
				textHeight += currentLineLeading;
			}
		}

		if (autoSize != NONE)
		{
			switch (autoSize)
			{
				case LEFT, RIGHT, CENTER:
					if (!wordWrap /*&& (width < textWidthWithWhitespace + 4)*/)
					{
						width = textWidthWithWhitespace + 4;
					}

					height = textHeight + 4;
					bottomScrollV = numLines;

				default:
			}
		}

		if (textWidthWithWhitespace > width - 4)
		{
			maxScrollH = Std.int(textWidthWithWhitespace - width + 4); // TODO: incorrect
		}
		else
		{
			maxScrollH = 0;
		}

		if (scrollH > maxScrollH) scrollH = maxScrollH;
	}

	private function getLayoutGroups():Void
	{
		layoutGroups.length = 0;

		if (text == null || text == "") return;

		#if !openfl_disable_text_measurement_cache
		__shapeCache.trim();
		#end

		var rangeIndex = -1;
		var formatRange:TextFormatRange = null;
		var font:Font = null;

		var currentFormat = TextField.__defaultTextFormat.clone();

		// line metrics
		var leading = 0; // the leading of the 0th character in a line is what's used for the whole line
		var ascent = 0.0, maxAscent = 0.0;
		var descent = 0.0;

		// paragraph metrics
		var align:TextFormatAlign = LEFT; // the metrics of the 0th character in a paragraph are used for the whole paragraph
		var blockIndent = 0;
		var bullet = false;
		var indent = 0;
		var leftMargin = 0;
		var rightMargin = 0;
		var firstLineOfParagraph = true;

		// var tabStops = null; // TODO: maybe there's a better init value (not sure what this actually is)

		var layoutGroup:TextLayoutGroup = null, positions = null;
		var widthValue = 0.0, heightValue = 0, maxHeightValue = 0;
		var previousSpaceIndex = -2; // -1 equals not found, -2 saves extra comparison in `breakIndex == previousSpaceIndex`
		var previousBreakIndex = -1;
		var spaceIndex = text.indexOf(" ");
		var breakCount = 0;
		var breakIndex = breakCount < lineBreaks.length ? lineBreaks[breakCount] : -1;

		var offsetX = 0.0;
		var offsetY = 0.0;
		var textIndex = 0;
		var lineIndex = 0;

		#if !js
		inline
		#end
		function getPositions(text:UTF8String, startIndex:Int, endIndex:Int):Array< #if (js && html5) Float #else GlyphPosition #end>
		{
			// TODO: optimize

			var letterSpacing = 0.0;

			if (formatRange.format.letterSpacing != null)
			{
				letterSpacing = formatRange.format.letterSpacing;
			}

			#if (js && html5)
			function html5Positions():Array<Float>
			{
				var positions:Array<Float> = [];

				if (__useIntAdvances == null)
				{
					__useIntAdvances = ~/Trident\/7.0/.match(Browser.navigator.userAgent); // IE
				}

				if (__useLetterSpacing == null)
				{
					__useLetterSpacing = js.Lib.typeof(untyped __context.letterSpacing) != "undefined";
				}

				if (__useIntAdvances)
				{
					// slower, but more accurate if browser returns Int measurements

					var previousWidth = 0.0;
					var width:Float;

					for (i in startIndex...endIndex)
					{
						width = measureText(text.substring(startIndex, i + 1));

						var advance = width - previousWidth;
						if (__useLetterSpacing && i > 0) advance += letterSpacing;

						positions.push(advance);

						previousWidth = width;
					}
				}
				else
				{
					for (i in startIndex...endIndex)
					{
						var advance:Float;

						if (i < text.length - 1)
						{
							// Advance can be less for certain letter combinations, e.g. 'Yo' vs. 'Do'
							var nextWidth = measureText(text.charAt(i + 1));
							var twoWidths = measureText(text.substr(i, 2));
							advance = twoWidths - nextWidth;
						}
						else
						{
							advance = __context.measureText(text.charAt(i)).width;
						}

						if (__useLetterSpacing && i > 0) advance += letterSpacing;

						positions.push(advance);
					}
				}

				return positions;
			}
			// TODO: Smarter caching for justify
			if (currentFormat.align == JUSTIFY)
			{
				return html5Positions();
			}

			#if openfl_disable_text_measurement_cache
			return html5Positions();
			#else
			return __shapeCache.cache(formatRange, html5Positions, text.substring(startIndex, endIndex));
			#end
			#else
			if (__textLayout == null)
			{
				__textLayout = new TextLayout();
			}

			var width = 0.0;

			__textLayout.text = null;
			__textLayout.font = font;

			if (formatRange.format.size != null)
			{
				__textLayout.size = formatRange.format.size;
			}

			__textLayout.letterSpacing = letterSpacing;

			var autoHint = (antiAliasType != ADVANCED || sharpness < 400);

			if (__textLayout.autoHint != autoHint || __textLayout.embedded != embedFonts)
			{
				__textLayout.autoHint = autoHint;
				__textLayout.embedded = embedFonts;

				#if !openfl_disable_text_measurement_cache
				// What was measured before has other widths
				__shapeCache = new ShapeCache();
				#end
			}

			// __textLayout.direction = RIGHT_TO_LEFT;
			// __textLayout.script = ARABIC;

			__textLayout.text = text.substring(startIndex, endIndex);

			// TODO:Smarter caching for justify
			if (currentFormat.align == JUSTIFY)
			{
				return __textLayout.positions;
			}

			#if openfl_disable_text_measurement_cache
			return __textLayout.positions;
			#else
			return __shapeCache.cache(formatRange, __textLayout);
			#end
			#end
		} #if !js inline #end function getPositionsWidth(positions:#if (js && html5) Array<Float> #else Array<GlyphPosition> #end):Float

		{
			var width = 0.0;

			for (position in positions)
			{
				#if (js && html5)
				width += position;
				#else
				width += position.advance.x;
				#end
			}

			return width;
		}

		#if !js inline #end function getTextWidth(text:String):Float

		{
			#if (js && html5)
			return measureText(text);
			#else
			if (__textLayout == null)
			{
				__textLayout = new TextLayout();
			}

			var width = 0.0;

			__textLayout.text = null;
			__textLayout.font = font;

			if (formatRange.format.size != null)
			{
				__textLayout.size = formatRange.format.size;
			}

			// __textLayout.direction = RIGHT_TO_LEFT;
			// __textLayout.script = ARABIC;

			__textLayout.text = text;

			for (position in __textLayout.positions)
			{
				width += position.advance.x;
			}

			return width;
			#end
		}

		#if !js inline #end function getBaseX():Float

		{
			// TODO: swap margins in RTL
			return GUTTER + leftMargin + blockIndent + (bullet ? BULLET_INDENT : 0) + (firstLineOfParagraph ? indent : 0);
		}

		#if !js inline #end function getWrapWidth():Float

		{
			// TODO: swap margins in RTL
			return width - GUTTER - rightMargin - getBaseX();
		}

		#if !js inline #end function nextLayoutGroup(startIndex, endIndex):Void

		{
			if (layoutGroup == null || layoutGroup.startIndex != layoutGroup.endIndex)
			{
				layoutGroup = new TextLayoutGroup(formatRange.format, startIndex, endIndex);
				layoutGroups.push(layoutGroup);
			}
			else
			{
				layoutGroup.format = formatRange.format;
				layoutGroup.startIndex = startIndex;
				layoutGroup.endIndex = endIndex;
			}
		}

		#if !js inline #end function setLineMetrics():Void

		{
			if (currentFormat.__ascent != null)
			{
				ascent = currentFormat.size * currentFormat.__ascent;
				descent = currentFormat.size * currentFormat.__descent;
			}
			else if (#if lime font != null && font.unitsPerEM != 0 #else false #end)
			{
				#if lime
				ascent = (font.ascender / font.unitsPerEM) * currentFormat.size;
				descent = Math.abs((font.descender / font.unitsPerEM) * currentFormat.size);
				#end
			}
			else
			{
				ascent = currentFormat.size;
				descent = currentFormat.size * 0.185;
			}

			leading = currentFormat.leading;

			heightValue = Math.ceil(ascent + descent + leading);

			if (heightValue > maxHeightValue)
			{
				maxHeightValue = heightValue;
			}

			if (ascent > maxAscent)
			{
				maxAscent = ascent;
			}
		}

		#if !js inline #end function setParagraphMetrics():Void

		{
			firstLineOfParagraph = true;

			align = currentFormat.align != null ? currentFormat.align : LEFT;
			bullet = currentFormat.bullet == true;
			blockIndent = currentFormat.blockIndent != null ? currentFormat.blockIndent : 0;
			indent = currentFormat.indent != null ? currentFormat.indent : 0;
			leftMargin = currentFormat.leftMargin != null ? currentFormat.leftMargin : 0;
			rightMargin = currentFormat.rightMargin != null ? currentFormat.rightMargin : 0;

			if (currentFormat.tabStops != null)
			{
				// TODO, may not actually belong in paragraph metrics
			}
		}

		#if !js inline #end function nextFormatRange():Bool

		{
			if (rangeIndex < textFormatRanges.length - 1)
			{
				rangeIndex++;
				formatRange = textFormatRanges[rangeIndex];
				currentFormat.__merge(formatRange.format);

				#if (js && html5)
				var fontString = getFont(currentFormat);
				__context.font = fontString;
				#if openfl_measuretext_div
				__div.style.setProperty("font", fontString, null);
				#end
				#end

				font = getFontInstance(currentFormat);

				return true;
			}

			return false;
		}

		#if !js inline #end function setFormattedPositions(startIndex:Int, endIndex:Int)

		{
			// sets the positions of the text from start to end, including format changes if there are any
			if (startIndex >= endIndex)
			{
				positions = [];
				widthValue = 0;
			}
			else if (endIndex <= formatRange.end)
			{
				positions = getPositions(text, startIndex, endIndex);
				widthValue = getPositionsWidth(positions);
			}
			else
			{
				var tempIndex = startIndex;
				var tempRangeEnd = formatRange.end;
				var countRanges = 0;

				positions = [];
				widthValue = 0;

				while (true)
				{
					if (tempIndex != tempRangeEnd)
					{
						var tempPositions = getPositions(text, tempIndex, tempRangeEnd);
						positions = positions.concat(tempPositions);
					}

					if (tempRangeEnd != endIndex)
					{
						if (!nextFormatRange())
						{
							Log.warn("You found a bug in OpenFL's text code! Please save a copy of your project and create an issue on GitHub so we can fix this.");
							break;
						}

						tempIndex = tempRangeEnd;
						tempRangeEnd = endIndex < formatRange.end ? endIndex : formatRange.end;

						countRanges++;
					}
					else
					{
						widthValue = getPositionsWidth(positions);
						break;
					}
				}

				rangeIndex -= countRanges + 1;
				nextFormatRange(); // get back to the formatRange and font
			}
		}

		#if !js inline #end function placeFormattedText(endIndex:Int):Void

		{
			if (endIndex <= formatRange.end)
			{
				// don't worry about placing multiple formats if a space or break happens first

				positions = getPositions(text, textIndex, endIndex);
				widthValue = getPositionsWidth(positions);

				nextLayoutGroup(textIndex, endIndex);

				layoutGroup.positions = positions;
				layoutGroup.offsetX = offsetX + getBaseX();
				layoutGroup.ascent = ascent;
				layoutGroup.descent = descent;
				layoutGroup.leading = leading;
				layoutGroup.lineIndex = lineIndex;
				layoutGroup.firstLineOfParagraph = firstLineOfParagraph;
				layoutGroup.offsetY = offsetY + GUTTER;
				layoutGroup.width = widthValue;
				layoutGroup.height = heightValue;

				offsetX += widthValue;

				if (endIndex == formatRange.end)
				{
					layoutGroup = null;
					nextFormatRange();
					setLineMetrics();
				}
			}
			else
			{
				// fill in all text from start to end, including any format changes

				while (true)
				{
					var tempRangeEnd = endIndex < formatRange.end ? endIndex : formatRange.end;

					if (textIndex != tempRangeEnd)
					{
						positions = getPositions(text, textIndex, tempRangeEnd);
						widthValue = getPositionsWidth(positions);

						nextLayoutGroup(textIndex, tempRangeEnd);

						layoutGroup.positions = positions;
						layoutGroup.offsetX = offsetX + getBaseX();
						layoutGroup.ascent = ascent;
						layoutGroup.descent = descent;
						layoutGroup.leading = leading;
						layoutGroup.lineIndex = lineIndex;
						layoutGroup.firstLineOfParagraph = firstLineOfParagraph;
						layoutGroup.offsetY = offsetY + GUTTER;
						layoutGroup.width = widthValue;
						layoutGroup.height = heightValue;

						offsetX += widthValue;

						textIndex = tempRangeEnd;
					}

					if (tempRangeEnd == formatRange.end) layoutGroup = null;

					if (tempRangeEnd == endIndex) break;

					if (!nextFormatRange())
					{
						Log.warn("You found a bug in OpenFL's text code! Please save a copy of your project and create an issue on GitHub so we can fix this.");
						break;
					}

					setLineMetrics();
				}
			}

			textIndex = endIndex;
		}

		#if !js inline #end function alignBaseline():Void

		{
			// aligns the baselines of all characters in a single line

			setLineMetrics();

			var i = layoutGroups.length;

			while (--i > -1)
			{
				var lg = layoutGroups[i];

				if (lg.lineIndex < lineIndex) break;
				if (lg.lineIndex > lineIndex) continue;

				lg.ascent = maxAscent;
				lg.height = maxHeightValue;
			}

			offsetY += maxHeightValue;

			maxAscent = 0.0;
			maxHeightValue = 0;

			++lineIndex;
			offsetX = 0;

			firstLineOfParagraph = false; // TODO: need to thoroughly test this
		}

		#if !js inline #end function breakLongWords(endIndex:Int):Void

		{
			// breaks up words that are too long to fit in a single line

			var remainingPositions = positions;
			var bufferCount:Int;
			var placeIndex:Int;
			var positionWidth:Float;
			var currentPosition:#if (js && html5) Float #else GlyphPosition #end;

			var tempWidth = getPositionsWidth(remainingPositions);
			var i = remainingPositions.length - 1;
			while (i >= 0)
			{
				// strip away the combined width of whitespace at the end of the
				// line. the whitespace's width should not be included in the
				// width of the preceding word when determining if that word is
				// too long to fit on the line.
				var currentCharCode = text.charCodeAt(textIndex + i);
				if (currentCharCode != 32 && currentCharCode != 9)
				{
					break;
				}
				var position = remainingPositions[i];
				#if (js && html5)
				tempWidth -= position;
				#else
				tempWidth -= position.advance.x;
				#end
				i--;
			}

			while (remainingPositions.length > 0 && offsetX + tempWidth > getWrapWidth())
			{
				i = bufferCount = 0;
				positionWidth = 0.0;

				while (offsetX + positionWidth < getWrapWidth())
				{
					currentPosition = remainingPositions[i];

					if (#if (js && html5) currentPosition #else currentPosition.advance.x #end == 0.0)
					{
						// skip Unicode character buffer positions
						i++;
						bufferCount++;
					}
					else
					{
						positionWidth += #if (js && html5) currentPosition #else currentPosition.advance.x #end;
						i++;
					}
				}

				// if there's no room to put even a single character, automatically wrap the next character
				if (i == bufferCount)
				{
					i = bufferCount + 1;
				}
				else
				{
					// remove characters until the text fits one line
					// because of combining letters potentially being broken up now, we have to redo the formatted positions each time
					// TODO: this may not work exactly with Unicode buffer characters...
					// TODO: maybe assume no combining letters, then compare result to i+1 and i-1 results?
					while (i > 1 && offsetX + positionWidth > getWrapWidth())
					{
						i--;

						if (i - bufferCount > 0)
						{
							setFormattedPositions(textIndex, textIndex + i - bufferCount);
							positionWidth = widthValue;
						}
						else
						{
							// TODO: does this run anymore?

							i = 1;
							bufferCount = 0;

							setFormattedPositions(textIndex, textIndex + 1);
							positionWidth = 0; // breaks out of the loops
						}
					}
				}

				placeIndex = textIndex + i - bufferCount;
				placeFormattedText(placeIndex);
				alignBaseline();

				setFormattedPositions(placeIndex, endIndex);

				remainingPositions = positions;
				tempWidth = widthValue;
			}

			// positions only contains the final unbroken line at the end
		}

		#if !js inline #end function placeText(endIndex:Int):Void

		{
			if (width >= GUTTER * 2 && wordWrap)
			{
				breakLongWords(endIndex);
			}

			placeFormattedText(endIndex);
		}

		nextFormatRange();
		setParagraphMetrics();
		setLineMetrics();

		var wrap:Bool;
		var maxLoops = text.length +
			1; // Do an extra iteration to ensure a LayoutGroup is created in case the last line is empty (multiline or trailing line break).
		// TODO: check if the +1 is still needed, since the extra layout group is handled separately

		while (textIndex < maxLoops)
		{
			if ((breakIndex > -1) && (spaceIndex == -1 || breakIndex < spaceIndex))
			{
				// if a line break is the next thing that needs to be dealt with
				// TODO: when is this condition ever false?
				if (textIndex <= breakIndex)
				{
					setFormattedPositions(textIndex, breakIndex);
					placeText(breakIndex);

					layoutGroup = null;
				}
				else if (layoutGroup != null && layoutGroup.startIndex != layoutGroup.endIndex)
				{
					// Trim the last space from the line width, for correct TextFormatAlign.RIGHT alignment
					if (layoutGroup.endIndex == spaceIndex)
					{
						layoutGroup.width -= layoutGroup.getAdvance(layoutGroup.positions.length - 1);
					}

					layoutGroup = null;
				}

				alignBaseline();

				// TODO: is this necessary or already handled by placeText above?
				if (formatRange.end == breakIndex)
				{
					nextFormatRange();
					setLineMetrics();
				}

				textIndex = breakIndex + 1;
				previousBreakIndex = breakIndex;
				breakCount++;
				breakIndex = breakCount < lineBreaks.length ? lineBreaks[breakCount] : -1;

				// The next paragraph has the format of its first character, not the one of the line break
				if (formatRange.end == textIndex && nextFormatRange())
				{
					setLineMetrics();
				}

				setParagraphMetrics();
			}
			else if (spaceIndex > -1)
			{
				// if a space is the next thing that needs to be dealt with

				if (layoutGroup != null && layoutGroup.startIndex != layoutGroup.endIndex)
				{
					layoutGroup = null;
				}

				wrap = false;

				while (true)
				{
					if (textIndex >= text.length) break;

					var endIndex = -1;

					if (spaceIndex == -1)
					{
						endIndex = breakIndex;
					}
					else
					{
						endIndex = spaceIndex + 1;

						if (breakIndex > -1 && breakIndex < endIndex)
						{
							endIndex = breakIndex;
						}
					}

					if (endIndex == -1)
					{
						endIndex = text.length;
					}

					setFormattedPositions(textIndex, endIndex);

					if (align == JUSTIFY)
					{
						if (positions.length > 0 && textIndex == previousSpaceIndex)
						{
							// Trim left space of this word
							textIndex++;

							var spaceWidth = #if (js && html5) positions.shift() #else positions.shift().advance.x #end;
							widthValue -= spaceWidth;
							offsetX += spaceWidth;
						}

						if (positions.length > 0 && endIndex == spaceIndex + 1)
						{
							// Trim right space of this word
							endIndex--;

							var spaceWidth = #if (js && html5) positions.pop() #else positions.pop().advance.x #end;
							widthValue -= spaceWidth;
						}
					}

					if (wordWrap)
					{
						if (offsetX + widthValue > getWrapWidth())
						{
							wrap = true;

							if (positions.length > 0 && endIndex == spaceIndex + 1)
							{
								// if last letter is a space, avoid word wrap if possible
								// TODO: Handle multiple spaces
								var lastPosition = positions[positions.length - 1];
								var spaceWidth = #if (js && html5) lastPosition #else lastPosition.advance.x #end;

								if (offsetX + widthValue - spaceWidth <= getWrapWidth())
								{
									wrap = false;
								}
							}
						}
					}

					if (wrap)
					{
						if (align != JUSTIFY && (layoutGroup != null || layoutGroups.length > 0))
						{
							var previous = layoutGroup;
							if (previous == null)
							{
								previous = layoutGroups[layoutGroups.length - 1];
							}

							// For correct selection rectangles and alignment, trim the trailing space of the previous line:
							previous.width -= previous.getAdvance(previous.positions.length - 1);
							previous.endIndex--;
						}

						var i = layoutGroups.length - 1;
						var offsetCount = 0;

						while (i >= 0)
						{
							layoutGroup = layoutGroups[i];

							if (i > 0 && layoutGroup.startIndex > previousSpaceIndex)
							{
								offsetCount++;
							}
							else
							{
								break;
							}

							i--;
						}

						if (textIndex == previousSpaceIndex + 1)
						{
							alignBaseline();
						}

						offsetX = 0;

						if (offsetCount > 0)
						{
							var bumpX = layoutGroups[layoutGroups.length - offsetCount].offsetX;

							for (i in (layoutGroups.length - offsetCount)...layoutGroups.length)
							{
								layoutGroup = layoutGroups[i];
								layoutGroup.offsetX -= bumpX;
								layoutGroup.offsetY = offsetY + GUTTER;
								layoutGroup.lineIndex = lineIndex;
								layoutGroup.firstLineOfParagraph = firstLineOfParagraph;
								offsetX += layoutGroup.width;
							}
						}

						placeText(endIndex);

						wrap = false;
					}
					else
					{
						if (layoutGroup != null && textIndex == spaceIndex && previousSpaceIndex != spaceIndex - 1)
						{
							// TODO: does this case ever happen?
							if (align != JUSTIFY)
							{
								layoutGroup.endIndex = spaceIndex;
								layoutGroup.positions = layoutGroup.positions.concat(positions);
								layoutGroup.width += widthValue;
							}
							offsetX += widthValue;

							textIndex = endIndex;
						}
						else if (layoutGroup == null || align == JUSTIFY)
						{
							placeText(endIndex);
							if (endIndex == text.length) alignBaseline();
						}
						else
						{
							var tempRangeEnd = endIndex < formatRange.end ? endIndex : formatRange.end;

							if (tempRangeEnd < endIndex)
							{
								positions = getPositions(text, textIndex, tempRangeEnd);
								widthValue = getPositionsWidth(positions);
							}

							layoutGroup.endIndex = tempRangeEnd;
							layoutGroup.positions = layoutGroup.positions.concat(positions);
							layoutGroup.width += widthValue;

							offsetX += widthValue;

							if (tempRangeEnd == formatRange.end)
							{
								layoutGroup = null;
								nextFormatRange();
								setLineMetrics();

								textIndex = tempRangeEnd;

								if (tempRangeEnd != endIndex)
								{
									placeFormattedText(endIndex);
								}
							}

							// If next char is newline, process it immediately and prevent useless extra layout groups
							// TODO: is this needed?
							if (breakIndex == endIndex) endIndex++;

							textIndex = endIndex;

							if (endIndex == text.length)
							{
								alignBaseline();

								if (breakIndex != -1)
								{
									previousBreakIndex = breakIndex;
									breakCount++;
									breakIndex = breakCount < lineBreaks.length ? lineBreaks[breakCount] : -1;
								}
							}
						}
					}

					var nextSpaceIndex = text.indexOf(" ", textIndex);

					// Check if we can continue wrapping this line until the next line-break or end-of-String.
					// When `previousSpaceIndex == breakIndex`, the loop has finished growing layoutGroup.endIndex until the end of this line.

					if (breakIndex == previousSpaceIndex)
					{
						layoutGroup.endIndex = breakIndex;

						if (breakIndex - layoutGroup.startIndex - layoutGroup.positions.length < 0)
						{
							// Newline has no size
							layoutGroup.positions.push(#if (js && html5) 0.0 #else null #end);
						}

						textIndex = breakIndex + 1;
					}

					previousSpaceIndex = spaceIndex;
					spaceIndex = nextSpaceIndex;

					if ((breakIndex > -1 && breakIndex <= textIndex && (spaceIndex > breakIndex || spaceIndex == -1))
						|| textIndex > text.length)
					{
						break;
					}
				}
			}
			else
			{
				if (textIndex < text.length)
				{
					// if there are no line breaks or spaces to deal with next, place all remaining text
					setFormattedPositions(textIndex, text.length);
					placeText(text.length);

					alignBaseline();
				}

				textIndex++;
			}
		}

		// if final char is a line break, create an empty layoutGroup for it
		if (previousBreakIndex == textIndex - 2 && previousBreakIndex > -1)
		{
			nextLayoutGroup(textIndex - 1, textIndex - 1);

			layoutGroup.positions = [];
			layoutGroup.ascent = ascent;
			layoutGroup.descent = descent;
			layoutGroup.leading = leading;
			layoutGroup.lineIndex = lineIndex;
			layoutGroup.firstLineOfParagraph = firstLineOfParagraph;
			layoutGroup.offsetX = getBaseX(); // TODO: double check it doesn't default to GUTTER or something
			layoutGroup.offsetY = offsetY + GUTTER;
			layoutGroup.width = 0;
			layoutGroup.height = heightValue;
		}

		#if openfl_trace_text_layout_groups
		for (lg in layoutGroups)
		{
			Log.info('LG ${lg.positions.length - (lg.endIndex - lg.startIndex)},line:${lg.lineIndex},w:${lg.width},h:${lg.height},x:${Std.int(lg.offsetX)},y:${Std.int(lg.offsetY)},"${text.substring(lg.startIndex, lg.endIndex)}",${lg.startIndex},${lg.endIndex}');
		}
		#end
	}

	#if (js && html5)
	private function measureText(text:String):Float
	{
		#if openfl_measuretext_div
		__div.innerHTML = StringTools.replace(text, " ", "&nbsp;");
		return __div.clientWidth;
		#else
		return __context.measureText(text).width;
		#end
	}
	#end

	public function restrictText(value:UTF8String):UTF8String
	{
		if (value == null)
		{
			return value;
		}

		if (__restrictRegexp != null)
		{
			value = __restrictRegexp.split(value).join("");
		}

		// if (maxChars > 0 && value.length > maxChars) {

		// 	value = value.substr (0, maxChars);

		// }

		return value;
	}

	private function setTextAlignment():Void
	{
		var lineIndex = -1;
		var offsetX = 0.0;
		var totalWidth = this.width - 4; // TODO: do margins and stuff affect this?
		var group:TextLayoutGroup;
		var lineLength:Int;
		var lineMeasurementsDirty = false;

		for (i in 0...layoutGroups.length)
		{
			group = layoutGroups[i];

			if (group.lineIndex != lineIndex)
			{
				lineIndex = group.lineIndex;
				totalWidth = this.width - GUTTER * 2 - group.format.rightMargin;

				switch (group.format.align)
				{
					case CENTER:
						if (lineWidths[lineIndex] < totalWidth)
						{
							offsetX = Math.round((totalWidth - lineWidths[lineIndex]) / 2);
						}
						else
						{
							offsetX = 0;
						}

					case RIGHT:
						if (lineWidths[lineIndex] < totalWidth)
						{
							offsetX = Math.round(totalWidth - lineWidths[lineIndex]);
						}
						else
						{
							offsetX = 0;
						}

					case JUSTIFY:
						if (lineWidths[lineIndex] < totalWidth)
						{
							lineLength = 1;

							for (j in (i + 1)...layoutGroups.length)
							{
								if (layoutGroups[j].lineIndex == lineIndex)
								{
									if (j == 0 || text.charCodeAt(layoutGroups[j].startIndex - 1) == " ".code)
									{
										lineLength++;
									}
								}
								else
								{
									break;
								}
							}

							if (lineLength > 1)
							{
								group = layoutGroups[i + lineLength - 1];

								var endChar = text.charCodeAt(group.endIndex);
								if (group.endIndex < text.length && endChar != "\n".code && endChar != "\r".code)
								{
									offsetX = (totalWidth - lineWidths[lineIndex]) / (lineLength - 1);
									lineMeasurementsDirty = true;

									var j = 1;
									do
									{
										// if (text.charCodeAt (layoutGroups[j].startIndex - 1) != " ".code) {

										// 	layoutGroups[i + j].offsetX += (offsetX * (j-1));
										// 	j++;

										// }

										layoutGroups[i + j].offsetX += (offsetX * j);
									}
									while (++j < lineLength);
								}
							}
						}

						offsetX = 0;

					default:
						offsetX = 0;
				}
			}

			if (offsetX > 0)
			{
				group.offsetX += offsetX;
			}
		}

		if (lineMeasurementsDirty)
		{
			// TODO: Better way to fix justify textWidth?

			getLineMeasurements();
		}
	}

	private function setBullets():Void
	{
		bullets = [];

		var lineIndex = -1;

		for (group in layoutGroups)
		{
			if (group.lineIndex == lineIndex) continue;
			lineIndex = group.lineIndex;

			// Flash draws none for a paragraph without text
			if (!group.format.bullet || !group.firstLineOfParagraph || group.startIndex == group.endIndex) continue;

			var bullet = new TextLayoutGroup(group.format, group.startIndex, group.startIndex);
			bullet.lineIndex = lineIndex;
			bullet.offsetX = group.offsetX - BULLET_INDENT / 2;
			bullet.offsetY = group.offsetY;
			bullet.ascent = group.ascent;
			bullet.descent = group.descent;
			bullet.leading = group.leading;
			bullet.height = group.height;
			bullet.width = 0;

			#if (js && html5)
			bullet.positions = [0.0];
			#else
			var layout = new TextLayout();
			layout.font = getFontInstance(group.format);
			layout.size = group.format.size;
			layout.text = BULLET;
			bullet.positions = layout.positions;
			#end

			bullets.push(bullet);
		}
	}

	public function trimText(value:UTF8String):UTF8String
	{
		if (value == null)
		{
			return value;
		}

		if (maxChars > 0 && value.length > maxChars)
		{
			value = value.substr(0, maxChars);
		}

		return value;
	}

	private function update():Void
	{
		if (text == null /*|| text == ""*/ || textFormatRanges.length == 0)
		{
			lineAscents.length = 0;
			lineBreaks.length = 0;
			lineDescents.length = 0;
			lineLeadings.length = 0;
			lineHeights.length = 0;
			lineWidths.length = 0;
			layoutGroups.length = 0;
			bullets = [];

			textWidth = 0;
			textHeight = 0;
			__textWidthWithIndents = 0;
			numLines = 1;
			maxScrollH = 0;
			maxScrollV = 1;
			bottomScrollV = 1;
		}
		else
		{
			getLineBreaks();
			getLayoutGroups();
			getLineMeasurements();
			setTextAlignment();
			setBullets();
		}

		getBounds();
	}

	// Get & Set Methods
	private function get_bottomScrollV():Int
	{
		// TODO: only update when dirty
		if (numLines == 1 || lineHeights == null)
		{
			return 1;
		}
		else
		{
			var ret = lineHeights.length;
			// TODO: update for loop with leading checks, remove below line. Leading of lineIndex == bottomScroll is ignored
			var tempHeight = (lineLeadings.length == ret) ? -lineLeadings[ret - 1] : 0.0;

			for (i in (scrollV > 0 ? scrollV : 1) - 1...lineHeights.length)
			{
				var lineHeight = lineHeights[i];

				tempHeight += lineHeight;

				if (tempHeight > height - 4)
				{
					ret = i + (tempHeight - height >= 0 ? 0 : 1);
					break;
				}

				/*if (tempHeight + lineHeights[i] <= height - 4)
					{

						tempHeight += lineHeights[i];
					}
					else
					{
						ret = i;
						break;
				}*/
			}

			if (ret < scrollV) return scrollV;

			// if (ret < lineHeights.length)
			// {
			// ret++;
			// }
			return ret;
		}
	}

	private function get_maxScrollV():Int
	{
		// TODO: only update when dirty
		if (numLines == 1 || lineHeights == null)
		{
			return 1;
		}
		else
		{
			var i = numLines - 1, tempHeight = 0.0;
			var j = i;
			// TODO: update while loop with leading checks. Leading of lineIndex == bottomScroll is ignored

			while (i >= 0)
			{
				tempHeight += lineHeights[i];

				if (tempHeight > height - 4)
				{
					i += (tempHeight - height < 0 ? 1 : 2);
					break;
				}
				i--;
			}
			/*if (tempHeight + lineHeights[i] <= height - 4)
					{
						tempHeight += lineHeights[i];
						i--;
					}
					else
						break;
				}
			}*/

			// if (i == j) i = numLines; // maxScrollV defaults to numLines if the height - 4 is less than the line's height
			// TODO: check if it's based on the first or last line's height
			// else
			//	i += 1;
			if (i < 1) return 1;
			return i;
		}
	}

	private function set_restrict(value:String):String
	{
		if (restrict == value)
		{
			return restrict;
		}

		restrict = value;

		if (restrict == null || restrict.length == 0)
		{
			__restrictRegexp = null;
		}
		else
		{
			__restrictRegexp = createRestrictRegexp(value);
		}

		return restrict;
	}

	private function get_scrollV():Int
	{
		if (numLines == 1 || lineHeights == null) return 1;

		var max = maxScrollV;

		// TODO: Does maxScrollV return the wrong value(+1) in some cases?
		if (scrollV > max) return max;

		return scrollV;
	}

	private function set_scrollV(value:Int):Int
	{
		if (value < 1) value = 1;
		else if (value > maxScrollV) value = maxScrollV;

		return scrollV = value;
	}

	private function set_text(value:String):String
	{
		return text = value;
	}
}

private class DefaultFontSet
{
	private var bold:Font;
	private var boldItalic:Font;
	private var italic:Font;
	private var normal:Font;

	public function new(normal:Font, bold:Font = null, italic:Font = null, boldItalic:Font = null)
	{
		this.normal = normal;
		this.bold = bold;
		this.italic = italic;
		this.boldItalic = boldItalic;
	}

	public inline function getFont(isBold:Bool, isItalic:Bool):Font
	{
		if (isBold && isItalic && boldItalic != null)
		{
			return boldItalic;
		}
		if (isItalic && italic != null)
		{
			return italic;
		}
		if (isBold && bold != null)
		{
			return bold;
		}
		return normal;
	}
}
#end
