package openfl.media._internal;

#if (js && html5 && lime_howlerjs)
import js.html.audio.GainNode;
import lime._internal.backend.html5.HTML5AudioSource;
import lime.math.Vector4;
import lime.media.AudioSource;
import lime.media.howlerjs.Howler;

/**
	Lime's part of a sound in the browser, which pans a stereo sound as Flash
	does: each side only gets louder or less loud. Howler places all sounds in
	3D, where a stereo sound that moves to one side takes the other side along.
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
	private var panner:Dynamic;

	public function new(parent:AudioSource)
	{
		super(parent);

		// What the one of Lime's that this one replaces was told
		var backend = parent.__backend;
		length = backend.length;
		loops = backend.loops;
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

		var howl:Dynamic = parent.buffer != null ? parent.buffer.__srcHowl : null;

		// Howler must not hear of a sound that has not started: while it loads, it would wait for that one forever, and
		// play nothing. Sounds that it plays through an audio element have no position.
		if (howl != null && id != -1 && howl._webAudio)
		{
			if (howl.state() == "loaded")
			{
				place(howl, id);
			}
			else
			{
				// As Howler does with its own changes until then
				howl._queue.push({event: "pos", action: place.bind(howl, id)});
			}
		}

		return position;
	}

	private function place(howl:Dynamic, id:Int):Void
	{
		// Right in front, where Howler leaves a stereo sound as it is. It gives a mono one the square root of a half on
		// each side, so that one is as loud with the gains below as where Howler would place it.
		howl.pos(0, 0, -1, id);

		var sound = howl._soundById(id);
		// It may have ended
		if (sound == null) return;

		if (panner != sound._panner)
		{
			// Howler leaves this one behind when it uses the sound again, and with it all that follows
			panner = sound._panner;
			var context = Howler.ctx;
			var splitter = context.createChannelSplitter(2);
			var merger = context.createChannelMerger(2);
			leftGain = context.createGain();
			rightGain = context.createGain();
			panner.disconnect();
			panner.connect(splitter);
			splitter.connect(leftGain, 0);
			splitter.connect(rightGain, 1);
			leftGain.connect(merger, 0, 0);
			rightGain.connect(merger, 0, 1);
			merger.connect(sound._node);
		}

		// What SoundTransform.pan sets leftToLeft and rightToRight to in Flash
		leftGain.gain.value = Math.sqrt(1 - position.x);
		rightGain.gain.value = Math.sqrt(1 + position.x);
	}
}
#end
