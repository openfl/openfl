package openfl.media._internal;

#if (js && html5 && lime_howlerjs)
import js.html.audio.ChannelMergerNode;
import js.html.audio.ChannelSplitterNode;
import js.html.audio.GainNode;
import lime._internal.backend.html5.HTML5AudioSource;
import lime.math.Vector4;
import lime.media.AudioSource;
import lime.media.howlerjs.Howler;

/**
	Lime's part of a sound in the browser, which pans sounds as Flash does: each
	side only gets louder or less loud, and a mono sound is on both. Howler
	places all sounds in 3D, where a stereo sound that moves to one side takes
	the other side along, and a mono one is less loud in the middle.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.media.AudioBuffer)
@:access(lime.media.AudioSource)
@SuppressWarnings("checkstyle:FieldDocComment")
class HowlerAudioSource extends HTML5AudioSource
{
	private var leftGain:GainNode;
	private var rightGain:GainNode;
	private var panner:GainNode;

	public function new(parent:AudioSource)
	{
		super(parent);

		// What the one of Lime's that this one replaces was told
		var backend = parent.__backend;
		length = backend.length;
		loops = backend.loops;
	}

	/**
		Howler takes no volume above 1 for a sound that it has started, and an
		audio element none at all.
	**/
	public override function setGain(value:Float):Float
	{
		var howl:Dynamic = getHowl();
		if (howl != null && !howl._webAudio) return super.setGain(Math.min(value, 1));

		var sound = howl != null ? howl._soundById(id) : null;

		if (sound != null)
		{
			// What it starts a sound with that is still loading
			sound._volume = value;
			sound._node.gain.value = value;
		}

		return gain = value;
	}

	/**
		Takes the pan as `x`. Lime also calls this each time the sound starts,
		as Howler makes another one for each loop.
	**/
	public override function setPosition(value:Vector4):Vector4
	{
		position.x = value.x;
		position.y = value.y;
		position.z = value.z;
		position.w = value.w;

		var howl:Dynamic = getHowl();

		// Howler's own pos() must not hear of a sound that has not started: while it loads, it would wait for that one
		// forever, and play nothing. What it plays through an audio element cannot be panned.
		if (howl != null && howl._webAudio)
		{
			var sound = howl._soundById(id);
			// There is none before it starts, or once it has ended
			if (sound != null) pan(sound);
		}

		return position;
	}

	private function getHowl():Dynamic
	{
		return parent.buffer != null ? parent.buffer.__srcHowl : null;
	}

	private function pan(sound:Dynamic):Void
	{
		if (panner == null || panner != sound._panner)
		{
			var context = Howler.ctx;
			var splitter:ChannelSplitterNode = context.createChannelSplitter(2);
			var merger:ChannelMergerNode = context.createChannelMerger(2);
			leftGain = context.createGain();
			rightGain = context.createGain();

			// Gives a mono sound to both sides
			panner = context.createGain();
			panner.channelCount = 2;
			panner.channelCountMode = EXPLICIT;

			panner.connect(splitter);
			splitter.connect(leftGain, 0);
			splitter.connect(rightGain, 1);
			leftGain.connect(merger, 0, 0);
			rightGain.connect(merger, 0, 1);
			merger.connect(sound._node);

			// Howler plays the sound through this from its next start, which follows at once, as Lime sets the time after
			// the position. It leaves this behind when it uses the sound again.
			sound._panner = panner;
		}

		// What SoundTransform.pan sets leftToLeft and rightToRight to in Flash
		leftGain.gain.value = Math.sqrt(1 - position.x);
		rightGain.gain.value = Math.sqrt(1 + position.x);
	}
}
#end
