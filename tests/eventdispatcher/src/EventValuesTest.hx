package;

import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.ActivityEvent;
import openfl.events.AsyncErrorEvent;
import openfl.events.DataEvent;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.FocusEvent;
import openfl.events.FullScreenEvent;
import openfl.events.GestureEvent;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.NetStatusEvent;
import openfl.events.PressAndTapGestureEvent;
import openfl.events.ProgressEvent;
import openfl.events.SampleDataEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.SoftKeyboardEvent;
import openfl.events.SoftKeyboardTrigger;
import openfl.events.TextEvent;
import openfl.events.TimerEvent;
import openfl.events.TouchEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.net.URLRequestHeader;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;
#if (!flash || air)
import openfl.display.StageOrientation;
import openfl.events.StageOrientationEvent;
#end
#if !flash
import openfl.events.PermissionEvent;
import openfl.permissions.PermissionStatus;
#end
#if (sys || air)
import openfl.events.DNSResolverEvent;
import openfl.events.DatagramSocketDataEvent;
import openfl.events.DeviceRotationEvent;
import openfl.events.FileListEvent;
import openfl.display.NativeWindowDisplayState;
import openfl.events.NativeWindowDisplayStateEvent;
import openfl.events.OutputProgressEvent;
import openfl.events.ScreenMouseEvent;
import openfl.events.ServerSocketConnectEvent;
#end

/**
	The expected values are those of AIR 32 on Windows.
**/
class EventValuesTest extends Test
{
	private function text(expected:String, event:Event):Void
	{
		#if flash
		// AIR 51 has one more
		Assert.equals(expected, StringTools.replace(event.toString(), " functionKey=false", ""));
		#else
		Assert.equals(expected, event.toString());

		// a listener that takes its event as Dynamic reads the same values
		var names = ~/ ([A-Za-z]+)=/g;
		names.map(expected, function(name)
		{
			var value:Dynamic = Reflect.field(event, name.matched(1));
			if (name.matchedRight() != "null]" && !StringTools.startsWith(name.matchedRight(), "null ")) Assert.notNull(value, name.matched(1));
			return "";
		});
		#end
	}

	public function test_toString()
	{
		text('[Event type="a" bubbles=true cancelable=true eventPhase=2]', new Event("a", true, true));
		text('[TimerEvent type="timer" bubbles=false cancelable=false eventPhase=2]', new TimerEvent(TimerEvent.TIMER));
		text('[ActivityEvent type="activity" bubbles=false cancelable=false eventPhase=2 activating=true]',
			new ActivityEvent(ActivityEvent.ACTIVITY, false, false, true));
		text('[DataEvent type="data" bubbles=true cancelable=true eventPhase=2 data="x"]', new DataEvent(DataEvent.DATA, true, true, "x"));
		text('[TextEvent type="link" bubbles=true cancelable=false eventPhase=2 text="t"]', new TextEvent(TextEvent.LINK, true, false, "t"));
		text('[ProgressEvent type="progress" bubbles=false cancelable=false eventPhase=2 bytesLoaded=1 bytesTotal=2]',
			new ProgressEvent(ProgressEvent.PROGRESS, false, false, 1, 2));
		text('[NetStatusEvent type="netStatus" bubbles=false cancelable=false eventPhase=2 info="i"]',
			new NetStatusEvent(NetStatusEvent.NET_STATUS, false, false, "i"));
		text('[FullScreenEvent type="fullScreen" bubbles=true cancelable=false eventPhase=2 fullScreen=true interactive=false]',
			new FullScreenEvent(FullScreenEvent.FULL_SCREEN, true, false, true));
		text('[HTTPStatusEvent type="httpStatus" bubbles=false cancelable=false eventPhase=2 status=200 redirected=true responseURL=null]',
			new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 200, true));
	}

	public function test_toString_errors()
	{
		text('[ErrorEvent type="error" bubbles=false cancelable=false eventPhase=2 text="t" errorID=4]',
			new ErrorEvent(ErrorEvent.ERROR, false, false, "t", 4));
		text('[IOErrorEvent type="ioError" bubbles=false cancelable=false eventPhase=2 text="t" errorID=4]',
			new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "t", 4));
		text('[SecurityErrorEvent type="securityError" bubbles=false cancelable=false eventPhase=2 text="t" errorID=4]',
			new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR, false, false, "t", 4));
		text('[AsyncErrorEvent type="asyncError" bubbles=false cancelable=false eventPhase=2 text="t" error=null errorID=0]',
			new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false, "t"));
		Assert.isTrue(StringTools.endsWith(new AsyncErrorEvent("a", false, false, "t", new Error("m", 3)).toString(), " errorID=3]"));

		// OpenFL adds the error, which Flash leaves out
		Assert.equals(0,
			new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR).toString()
				.indexOf('[UncaughtErrorEvent type="uncaughtError" bubbles=true cancelable=true eventPhase=2'));
	}

	public function test_toString_input()
	{
		text('[FocusEvent type="focusIn" bubbles=true cancelable=false eventPhase=2 relatedObject=null shiftKey=true keyCode=9 direction="none"]',
			new FocusEvent(FocusEvent.FOCUS_IN, true, false, null, true, 9));
		// Haxe's types for Flash don't have the arguments for these two
		var event:Dynamic = new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 65, 66, LEFT, true, false, true);
		event.commandKey = true;
		text('[KeyboardEvent type="keyDown" bubbles=true cancelable=false eventPhase=2 charCode=65 keyCode=66 keyLocation=1 '
			+ 'ctrlKey=true altKey=false shiftKey=true controlKey=false commandKey=true]',
			event);

		// stageX and stageY are 0 in Flash, and NaN in OpenFL, until the event is sent. NaN is written differently from target to target
		event = new MouseEvent(MouseEvent.CLICK, true, false, 1, 2, null, true, false, true, false, 3);
		event.commandKey = true;
		var stage = #if flash "0" #else Std.string(Math.NaN) #end;
		Assert.equals('[MouseEvent type="click" bubbles=true cancelable=false eventPhase=2 localX=1 localY=2 stageX=$stage stageY=$stage relatedObject=null '
			+ "ctrlKey=true altKey=false shiftKey=true buttonDown=false delta=3 commandKey=true controlKey=false clickCount=0]", event.toString());
	}

	public function test_toString_sampleData()
	{
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
		event.position = 2;
		event.data = null;
		text('[SampleDataEvent type="sampleData" bubbles=false cancelable=false eventPhase=2 position=2 data=null]', event);
	}

	public function test_toString_phaseChanges()
	{
		var texts = [];
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener("a", function(event:Event) texts.push(event.toString()));
		dispatcher.dispatchEvent(new Event("a"));
		Assert.equals('[Event type="a" bubbles=false cancelable=false eventPhase=2]', texts.join(" "));
	}

	#if (sys || air)
	public function test_toString_desktop()
	{
		text('[OutputProgressEvent type="outputProgress" bubbles=false cancelable=false eventPhase=2 bytesPending=3 bytesTotal=4]',
			new OutputProgressEvent(OutputProgressEvent.OUTPUT_PROGRESS, false, false, 3, 4));
		text('[DeviceRotationEvent type="update" bubbles=false cancelable=false timestamp=1 roll=2 pitch=3 yaw=4 quaternion=null]',
			new DeviceRotationEvent(DeviceRotationEvent.UPDATE, false, false, 1, 2, 3, 4));
		text('[DNSResolverEvent type="lookup" bubbles=false cancelable=false host="h" resourceRecords=null]',
			new DNSResolverEvent(DNSResolverEvent.LOOKUP, false, false, "h"));
		text('[DatagramSocketDataEvent type="data" bubbles=false cancelable=false srcAddress="1.2.3.4" srcPort=5 dstAddress="6.7.8.9" dstPort=10 data=null]',
			new DatagramSocketDataEvent(DatagramSocketDataEvent.DATA, false, false, "1.2.3.4", 5, "6.7.8.9", 10));
		text('[ServerSocketConnectEvent type="connect" bubbles=true cancelable=false socket=null]',
			new ServerSocketConnectEvent(ServerSocketConnectEvent.CONNECT, true));
	}

	public function test_ScreenMouseEvent_hasNoLocalPosition()
	{
		var event = new ScreenMouseEvent(ScreenMouseEvent.CLICK, false, false, 5, 6, false, false, false, false, false, false);
		Assert.equals(0, event.localX);
		Assert.equals(0, event.localY);
		Assert.equals(5, event.screenX);
		Assert.equals(6, event.screenY);
	}

	public function test_ScreenMouseEvent_noPosition()
	{
		// All of the arguments must be given to Haxe's type for AIR, and HashLink can't make an object with so many this way
		var event = #if flash Type.createInstance(ScreenMouseEvent, [ScreenMouseEvent.CLICK]) #else new ScreenMouseEvent(ScreenMouseEvent.CLICK) #end;
		notNumbers([event.screenX, event.screenY]);
		Assert.equals(0, event.localX);
		Assert.equals(0, event.localY);
	}
	#end

	public function test_toString_words()
	{
		text('[SoftKeyboardEvent type="a" bubbles=true cancelable=false relatedObject=null triggerType="userTriggered"]',
			new SoftKeyboardEvent("a", true, false, null, SoftKeyboardTrigger.USER_TRIGGERED));
		text('[SoftKeyboardEvent type="a" bubbles=true cancelable=false relatedObject=null triggerType="contentTriggered"]',
			new SoftKeyboardEvent("a", true, false, null, SoftKeyboardTrigger.CONTENT_TRIGGERED));
		text('[SoftKeyboardEvent type="a" bubbles=true cancelable=false relatedObject=null triggerType=null]',
			new SoftKeyboardEvent("a", true, false, null, null));
		#if (!flash || air)
		text('[StageOrientationEvent type="a" bubbles=true cancelable=false beforeOrientation="default" afterOrientation="rotatedLeft"]',
			new StageOrientationEvent("a", true, false, StageOrientation.DEFAULT, StageOrientation.ROTATED_LEFT));
		text('[StageOrientationEvent type="a" bubbles=false cancelable=false beforeOrientation="default" afterOrientation=null]',
			new StageOrientationEvent("a", false, false, StageOrientation.DEFAULT));
		#end
		#if !flash
		// AIR's own can't be made into text: it throws error 1069
		text('[PermissionEvent type="a" bubbles=false cancelable=false status="denied"]', new PermissionEvent("a"));
		text('[PermissionEvent type="a" bubbles=false cancelable=false status="onlyWhenInUse"]',
			new PermissionEvent("a", false, false, PermissionStatus.ONLY_WHEN_IN_USE));
		var permission = new PermissionEvent("a");
		permission.status = null;
		text('[PermissionEvent type="a" bubbles=false cancelable=false status=null]', permission);
		#end
	}

	#if (sys || air)
	public function test_toString_words_desktop()
	{
		text('[NativeWindowDisplayStateEvent type="a" bubbles=true cancelable=false beforeDisplayState="normal" afterDisplayState="minimized"]',
			new NativeWindowDisplayStateEvent("a", true, false, cast NativeWindowDisplayState.NORMAL, cast NativeWindowDisplayState.MINIMIZED));
	}
	#end

	public function test_clone_keepsNull()
	{
		var data = new DataEvent(DataEvent.DATA, false, false, "x");
		data.data = null;
		Assert.isNull(cast(data.clone(), DataEvent).data);
		var events:Array<TextEvent> = [
			new TextEvent(TextEvent.LINK), new ErrorEvent(ErrorEvent.ERROR), new IOErrorEvent(IOErrorEvent.IO_ERROR),
			new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR), new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR)
		];
		for (event in events)
		{
			event.text = null;
			Assert.isNull(cast(event.clone(), TextEvent).text, "clone of " + event);
			event.text = "t";
			Assert.equals("t", cast(event.clone(), TextEvent).text);
		}

		// Haxe's types for Flash don't have this one
		var focus:Dynamic = new FocusEvent(FocusEvent.FOCUS_IN);
		focus.direction = null;
		Assert.isNull(focus.clone().direction);
		focus.direction = "bottom";
		Assert.equals("bottom", focus.clone().direction);
	}

	#if (sys || air)
	public function test_clone_keepsNull_desktop()
	{
		var event = new DNSResolverEvent(DNSResolverEvent.LOOKUP);
		event.host = null;
		Assert.isNull(cast(event.clone(), DNSResolverEvent).host);
	}
	#end

	#if (sys || air)
	public function test_DatagramSocketDataEvent_canBeChanged()
	{
		var event = new DatagramSocketDataEvent(DatagramSocketDataEvent.DATA);
		Assert.isNull(event.data);
		var data = new ByteArray();
		event.data = data;
		event.srcAddress = "1.2.3.4";
		event.srcPort = 70000;
		event.dstAddress = null;
		event.dstPort = -1;
		Assert.isTrue(event.data == data);
		Assert.equals("1.2.3.4", event.srcAddress);
		Assert.equals(70000, event.srcPort);
		Assert.isNull(event.dstAddress);
		Assert.equals(-1, event.dstPort);

		var copy:DatagramSocketDataEvent = cast event.clone();
		Assert.isTrue(copy.data == data);
		Assert.equals("1.2.3.4", copy.srcAddress);
		Assert.equals(70000, copy.srcPort);
		Assert.isNull(copy.dstAddress);
		Assert.equals(-1, copy.dstPort);
	}

	public function test_FileListEvent_withoutFiles()
	{
		var event = new FileListEvent("ab");
		Assert.isNull(event.files);
		Assert.isFalse(event.bubbles);
		Assert.equals("ab", event.clone().type);
		#if !flash
		// the copy that AIR makes is an Event
		var copy:FileListEvent = cast event.clone();
		Assert.isNull(copy.files);
		#end
	}
	#end

	private function notNumbers(values:Array<Float>):Void
	{
		for (i in 0...values.length)
			Assert.isTrue(Math.isNaN(values[i]), "value " + i + " is " + values[i]);
	}

	// Where an event is that a program makes without a place. In OpenFL it has always been that of the object that gets it.
	private function noPlace(values:Array<Float>):Void
	{
		#if flash
		notNumbers(values);
		#else
		Assert.same([for (value in values) 0.0], values);
		#end
	}

	public function test_noPosition()
	{
		var mouse = new MouseEvent(MouseEvent.CLICK);
		noPlace([mouse.localX, mouse.localY]);
		notNumbers([mouse.stageX, mouse.stageY]);
		mouse = cast mouse.clone();
		noPlace([mouse.localX, mouse.localY]);

		var touch = new TouchEvent(TouchEvent.TOUCH_BEGIN);
		noPlace([touch.localX, touch.localY]);
		notNumbers([touch.sizeX, touch.sizeY, touch.pressure, touch.stageX, touch.stageY]);
		touch = cast touch.clone();
		noPlace([touch.localX, touch.localY]);
		notNumbers([touch.sizeX, touch.sizeY, touch.pressure]);
		// Haxe's types for Flash don't have this one
		notNumbers([Reflect.getProperty(touch, "timestamp")]);
	}

	public function test_position_given()
	{
		var mouse = new MouseEvent(MouseEvent.CLICK, true, false, 0, -2.5);
		Assert.equals(0, mouse.localX);
		Assert.equals(-2.5, mouse.localY);
		mouse = new MouseEvent(MouseEvent.CLICK, true, false, 3);
		Assert.equals(3, mouse.localX);
		noPlace([mouse.localY]);

		var touch = new TouchEvent(TouchEvent.TOUCH_BEGIN, true, false, 1, false, 0, 1, 2, 0, 0.5);
		Assert.same([0, 1, 2, 0, 0.5], [touch.localX, touch.localY, touch.sizeX, touch.sizeY, touch.pressure]);
	}

	public function test_noPosition_sent()
	{
		var sprite = new Sprite();
		sprite.x = 10;
		sprite.y = 20;
		sprite.scaleX = 2;
		var places:Array<Float> = [];
		sprite.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) places = [event.stageX, event.stageY]);
		sprite.addEventListener(TouchEvent.TOUCH_TAP, function(event:TouchEvent) places = [event.stageX, event.stageY]);
		for (event in ([new MouseEvent(MouseEvent.CLICK), new TouchEvent(TouchEvent.TOUCH_TAP)] : Array<Event>))
		{
			places = [];
			sprite.dispatchEvent(event);
			#if flash
			notNumbers(places);
			Assert.equals(2, places.length);
			#else
			Assert.same([10, 20], places);
			#end
		}
		sprite.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true, false, 3, 4));
		Assert.same([16, 24], places);
	}

	public function test_GestureEvent_noPosition()
	{
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP, true, false, null, 1, 2);
		Assert.equals(0, event.stageX);
		Assert.equals(0, event.stageY);
		event.localX = Math.NaN;
		notNumbers([event.stageX, event.stageY]);
		event.localX = 1;
		event.localY = Math.NaN;
		notNumbers([event.stageX, event.stageY]);
		event.localY = Math.POSITIVE_INFINITY;
		Assert.equals(0, event.stageX);
		Assert.equals(0, event.stageY);

		var tap = new PressAndTapGestureEvent(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP, true, false, null, 1, 2, Math.NaN, 4);
		Assert.equals(0, tap.stageX);
		notNumbers([tap.tapStageX, tap.tapStageY]);
	}

	public function test_DataEvent_dataIsTheText()
	{
		var event = new DataEvent(DataEvent.DATA, false, false, "x");
		Assert.equals("x", event.data);
		Assert.equals("x", event.text);
		Assert.equals("x", (event : Dynamic).data);
		event.data = "d";
		Assert.equals("d", (cast event.clone() : DataEvent).data);
		#if flash
		// one value with two names. In OpenFL they are two variables until version 10
		Assert.equals("d", event.text);
		#else
		Assert.equals("d", (event : {data:String}).data);
		#end
	}

	public function test_HTTPStatusEvent_clone()
	{
		var event = new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 200, true);
		event.responseURL = "u";
		event.responseHeaders = [new URLRequestHeader("a", "b")];
		var clone:HTTPStatusEvent = cast event.clone();
		Assert.equals("u", clone.responseURL);
		Assert.equals("b", clone.responseHeaders[0].value);
		Assert.equals(200, clone.status);
		Assert.isTrue(clone.redirected);
	}
}
