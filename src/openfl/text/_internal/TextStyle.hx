package openfl.text._internal;

#if !flash
/**
	How a stretch of text looks, with everything decided that a format may
	leave open: the font is found, and the sizes are numbers.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextStyle
{
	public static inline var BREAK_AUTO:Int = 0;
	public static inline var BREAK_ANY:Int = 1;
	public static inline var BREAK_NONE:Int = 2;
	public static inline var BREAK_ALL:Int = 3;

	// The baselines, with the ideographic top and bottom being where Flash has them: at the ascent and descent
	public static inline var ROMAN:Int = 0;
	public static inline var ASCENT:Int = 1;
	public static inline var DESCENT:Int = 2;
	public static inline var CENTER:Int = 3;

	/** The baseline of the line that `dominant` is put on. **/
	public var alignment:Int = ROMAN;

	public var alpha:Float = 1;

	/** Where a line may end in this text, one of the constants of this class. **/
	public var breaks:Int = BREAK_AUTO;

	public var color:Int = 0;

	/** The baseline of the text, or the edge of the graphic, that is put on the line's `alignment`. **/
	public var dominant:Int = ROMAN;

	/** OpenType features to turn on or off, as `"liga=0"`, or `null` for those of the font. **/
	public var features:Array<String>;

	public var face:TextFace;

	/** How far apart the tab stops are where a line has none of its own. **/
	public var defaultTab:Float = 48;

	/** Whether the text is that of a TextField, whose characters are spaced in twips and whole pixels. **/
	public var field:Bool = false;

	/** Whether this is a graphic of `width` and `height`, and not text. **/
	public var graphic:Bool = false;

	public var height:Float = 0;

	/** How much lower than on its baseline this stands. **/
	public var shift:Float = 0;

	public var size:Float;

	/** 1 if the letters are shown as capitals, -1 if they are shown as small letters. **/
	public var letterCase:Int = 0;

	/** Space that is added between two characters, before and after one of this style. **/
	public var trackingLeft:Float = 0;

	public var trackingRight:Float = 0;

	public var width:Float = 0;

	public function new(face:TextFace, size:Float)
	{
		this.face = face;
		this.size = size;
	}

	/** Where a baseline is in a box of this ascent and descent. **/
	public static function getBaseline(baseline:Int, ascent:Float, descent:Float):Float
	{
		return switch (baseline)
		{
			case ASCENT: -ascent;
			case DESCENT: descent;
			case CENTER: (descent - ascent) / 2;
			default: 0;
		}
	}

	/** Pixels above the baseline that a line has to leave for this text. **/
	public inline function getAscent():Float
	{
		return face == null ? 0 : face.ascent * size;
	}

	/** Pixels below the baseline that a line has to leave for this text. **/
	public inline function getDescent():Float
	{
		return face == null ? 0 : face.descent * size;
	}
}
#end
