package openfl.media;

#if !flash
/**
	The SoundTransform class contains properties for volume and panning.

	@see [Controlling sound volume and panning](https://books.openfl.org/openfl-developers-guide/working-with-sound/controlling-sound-volume-and-panning.html)
	@see `openfl.media.Sound`
	@see `openfl.media.SoundChannel.soundTransform`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class SoundTransform
{
	/**
		A value, from 0 (none) to 1 (all), specifying how much of the left input
		is played in the left speaker.
	**/
	public var leftToLeft:Float;

	/**
		A value, from 0 (none) to 1 (all), specifying how much of the left input
		is played in the right speaker.
	**/
	public var leftToRight:Float;

	/**
		The left-to-right panning of the sound, ranging from -1 (full pan left)
		to 1 (full pan right). A value of 0 represents no panning (balanced
		center between right and left).

		Setting it sets `leftToLeft` to the square root of `1 - pan`,
		`rightToRight` to that of `1 + pan`, and `leftToRight` and `rightToLeft`
		to 0. It is worked out from `leftToLeft` when it is read, and is 0 if
		`leftToRight` or `rightToLeft` is not.

		The following example sets the pan to 0.5 (half pan right) when
		starting to play a Sound.

		```haxe
		var transform = new SoundTransform(1.0, 0.5);
		var soundChannel = sound.play(0, 0, transform);
		```

		The following example sets the pan to -1 (full pan left) for a
		SoundChannel that is currently playing.

		```haxe
		var transform = soundChannel.soundTransform;
		transform.pan = -1.0;
		soundChannel.soundTransform = transform;
		```

		@see [Controlling sound volume and panning](https://books.openfl.org/openfl-developers-guide/working-with-sound/controlling-sound-volume-and-panning.html)
	**/
	#if !openfljs @:isVar #end public var pan(get, set):Float;

	/**
		A value, from 0 (none) to 1 (all), specifying how much of the right
		input is played in the left speaker.
	**/
	public var rightToLeft:Float;

	/**
		A value, from 0 (none) to 1 (all), specifying how much of the right
		input is played in the right speaker.
	**/
	public var rightToRight:Float;

	/**
		The volume, ranging from 0 (silent) to 1 (full volume).

		The following example sets the volume to 0.5 (half volume) when
		starting to play a Sound.

		```haxe
		var transform = new SoundTransform(0.5);
		var soundChannel = sound.play(0, 0, transform);
		```

		The following example sets the volume to 0.0 (silent) for a
		SoundChannel that is currently playing.

		```haxe
		var transform = soundChannel.soundTransform;
		transform.volume = 0.0;
		soundChannel.soundTransform = transform;
		```

		@see [Controlling sound volume and panning](https://books.openfl.org/openfl-developers-guide/working-with-sound/controlling-sound-volume-and-panning.html)
	**/
	public var volume:Float;

	// The pan that the levels were last set from
	@:noCompletion private var __pan:Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(SoundTransform.prototype, "pan", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_pan (); }"),
			set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_pan (v); }")
		});
	}
	#end

	/**
		Creates a SoundTransform object.

		@param vol     The volume, ranging from 0 (silent) to 1 (full volume).
		@param panning The left-to-right panning of the sound, ranging from -1
					   (full pan left) to 1 (full pan right). A value of 0
					   represents no panning (center).
	**/
	public function new(vol:Float = 1, panning:Float = 0)
	{
		volume = vol;
		pan = panning;
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:noCompletion @:dox(hide) public function clone():SoundTransform
	{
		// Reading the pan makes the levels follow one that was set by name
		var transform = new SoundTransform(volume, pan);
		transform.leftToLeft = leftToLeft;
		transform.leftToRight = leftToRight;
		transform.rightToLeft = rightToLeft;
		transform.rightToRight = rightToRight;
		return transform;
	}

	// Get & Set Methods
	@:noCompletion private function get_pan():Float
	{
		#if !openfljs
		// Reflect.setField(), with which tween libraries set it, writes to the variable and calls no set_pan()
		if (pan != __pan && !(Math.isNaN(pan) && Math.isNaN(__pan))) set_pan(pan);
		#end

		if (leftToRight != 0 || rightToLeft != 0) return 0;

		// The square of the root isn't always the number that was set, which a program may compare it with
		return leftToLeft == __getLevel(1 - __pan) ? __pan : 1 - leftToLeft * leftToLeft;
	}

	@:noCompletion private function set_pan(value:Float):Float
	{
		#if !openfljs
		pan = value;
		#end
		__pan = value;
		leftToLeft = __getLevel(1 - value);
		leftToRight = 0;
		rightToLeft = 0;
		rightToRight = __getLevel(1 + value);
		return value;
	}

	// Flash has NaN on the one side for a pan beyond the other, and then as the pan. A program that adds to the pan and
	// sets it back to 1 afterwards has to find a number.
	@:noCompletion private static inline function __getLevel(square:Float):Float
	{
		return square < 0 ? 0 : Math.sqrt(square);
	}
}
#else
typedef SoundTransform = flash.media.SoundTransform;
#end
