package;

import haxe.Timer;
import openfl.errors.TypeError;
import openfl.events.NetMonitorEvent;
import openfl.net.NetConnection;
import openfl.net.NetMonitor;
import openfl.net.NetStream;
import openfl.system.System;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class NetMonitorTest extends Test
{
	private var connection:NetConnection;
	private var ends:Array<Void->Void>;
	private var monitor:NetMonitor;
	private var streams:Array<NetStream>;

	public function setup():Void
	{
		connection = new NetConnection();
		connection.connect(null);
		ends = [];
		monitor = new NetMonitor();
		streams = [];
	}

	public function teardown():Void
	{
		for (end in ends)
			end();
		ends = null;
		monitor = null;
		streams = null;
	}

	private function create():NetStream
	{
		var stream = new NetStream(connection);
		streams.push(stream);
		return stream;
	}

	// Until the test ends, as a monitor may stay after it and would hear of the streams of other tests
	private function listen(monitor:NetMonitor, listener:NetMonitorEvent->Void):Void
	{
		monitor.addEventListener(NetMonitorEvent.NET_STREAM_CREATE, listener);
		ends.push(function() monitor.removeEventListener(NetMonitorEvent.NET_STREAM_CREATE, listener));
	}

	private static function has(monitor:NetMonitor, stream:NetStream):Bool
	{
		return monitor.listStreams().indexOf(stream) != -1;
	}

	public function test_listStreams()
	{
		var count = monitor.listStreams().length;
		var first = create();
		Assert.equals(count + 1, monitor.listStreams().length);
		Assert.isTrue(has(monitor, first));

		var second = create();
		Assert.equals(count + 2, monitor.listStreams().length);
		Assert.isTrue(has(monitor, first));
		Assert.isTrue(has(monitor, second));
	}

	public function test_listStreams_before()
	{
		// Those that were there before the monitor
		var stream = create();
		var later = new NetMonitor();
		Assert.isTrue(has(later, stream));
		Assert.equals(monitor.listStreams().length, later.listStreams().length);
	}

	public function test_listStreams_closed()
	{
		var closed = create();
		closed.close();
		Assert.isTrue(has(monitor, closed));

		var disposed = create();
		disposed.dispose();
		Assert.isTrue(has(monitor, disposed));
	}

	public function test_listStreams_copy()
	{
		var stream = create();
		var list = monitor.listStreams();
		Assert.isFalse(list == monitor.listStreams());
		Assert.isFalse(list.fixed);
		list.length = 0;
		Assert.isTrue(has(monitor, stream));
	}

	public function test_netStreamCreate()
	{
		var events:Array<NetMonitorEvent> = [];
		var listed = false;
		var target = null;
		listen(monitor, function(event:NetMonitorEvent)
		{
			events.push(event);
			target = event.target;
			listed = has(monitor, event.netStream);
			// It is ready to use
			Assert.isTrue(event.netStream.client == event.netStream);
		});

		var stream = create();
		Assert.equals(1, events.length);
		Assert.equals("netStreamCreate", events[0].type);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		Assert.isTrue(events[0].netStream == stream);
		Assert.isTrue(target == monitor);
		Assert.isTrue(listed);

		stream.close();
		Assert.equals(1, events.length);
	}

	public function test_netStreamCreate_monitors()
	{
		// In the order in which they were made
		var order = [];
		var events:Array<NetMonitorEvent> = [];
		var monitors = [for (i in 0...5) new NetMonitor()];
		for (i in 0...5)
		{
			listen(monitors[i], function(event:NetMonitorEvent)
			{
				order.push(i);
				events.push(event);
				// It stops the event of this monitor alone
				event.stopImmediatePropagation();
			});
		}

		create();
		Assert.equals("0 1 2 3 4", order.join(" "));
		Assert.isFalse(events[0] == events[1]);
	}

	public function test_netStreamCreate_new()
	{
		var heard = 0;
		// A monitor that is made while the event is dispatched lists the stream, but does not hear of it
		var later:NetMonitor = null;
		var listed = false;
		listen(monitor, function(event:NetMonitorEvent)
		{
			if (later != null) return;

			later = new NetMonitor();
			listen(later, function(_) heard++);
			listed = has(later, event.netStream);
		});

		create();
		Assert.isTrue(listed);
		Assert.equals(0, heard);
		create();
		Assert.equals(1, heard);
	}

	public function test_netStreamCreate_nested()
	{
		var order = [];
		var other = new NetMonitor();
		listen(monitor, function(event:NetMonitorEvent)
		{
			order.push("first");
			if (order.length == 1) create();
		});
		listen(other, function(event:NetMonitorEvent) order.push("second"));

		var count = monitor.listStreams().length;
		create();
		Assert.equals("first first second second", order.join(" "));
		Assert.equals(count + 2, monitor.listStreams().length);
	}

	public function test_failed()
	{
		var heard = 0;
		listen(monitor, function(_) heard++);
		var count = monitor.listStreams().length;
		#if flash
		// AIR ends when it makes another stream after one of a connection that is not connected
		Assert.raises(function() new NetStream(null), TypeError);
		Assert.equals(0, heard);
		Assert.equals(count, monitor.listStreams().length);
		#else
		// OpenFL has never thrown an error for these, so they are streams as others are
		new NetStream(null);
		Assert.equals(1, heard);
		new NetStream(new NetConnection());
		Assert.equals(2, heard);
		Assert.equals(count + 2, monitor.listStreams().length);
		#end
	}

	#if !flash
	/**
		An application that has only just begun, which the other tests are not.
	**/
	public function test_first()
	{
		withoutLists(function()
		{
			Assert.equals(0, new NetMonitor().listStreams().length);
		});

		withoutLists(function()
		{
			var stream = create();
			var first = new NetMonitor();
			Assert.equals(1, first.listStreams().length);
			Assert.isTrue(has(first, stream));
			create();
			Assert.equals(2, first.listStreams().length);
		});
	}

	public function test_noNetMonitor()
	{
		// A program without the class has no list
		var onCreate = @:privateAccess NetStream.__onCreate;
		@:privateAccess NetStream.__onCreate = null;
		var stream = create();
		@:privateAccess NetStream.__onCreate = onCreate;
		Assert.isFalse(has(monitor, stream));
		Assert.isTrue(has(monitor, create()));
	}

	#if (js && html5)
	public function test_noWeakRef()
	{
		// An older browser
		var window:Dynamic = js.Browser.window;
		var weakRef = window.WeakRef;
		Reflect.deleteField(window, "WeakRef");
		withoutLists(function()
		{
			var stream = create();
			var first = new NetMonitor();
			Assert.isTrue(has(first, stream));
			Assert.isTrue(has(first, create()));
		});
		window.WeakRef = weakRef;
		Assert.isTrue(has(monitor, create()));
	}
	#end

	private static function withoutLists(run:Void->Void):Void
	{
		@:privateAccess
		{
			var monitors = NetMonitor.__monitors;
			var streams = NetMonitor.__streams;
			NetMonitor.__monitors = null;
			NetMonitor.__streams = null;
			run();
			NetMonitor.__monitors = monitors;
			NetMonitor.__streams = streams;
		}
	}
	#end

	public function test_NetMonitorEvent()
	{
		var heard = 0;
		var event = new NetMonitorEvent("a");
		Assert.equals("a", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.netStream);
		Assert.equals("[NetMonitorEvent type=\"a\" bubbles=false cancelable=false eventPhase=2 netStream=null]", event.toString());

		var stream = create();
		event = new NetMonitorEvent("a", true, true, stream);
		Assert.isTrue(event.netStream == stream);
		var copy:NetMonitorEvent = cast event.clone();
		Assert.isTrue((copy is NetMonitorEvent));
		Assert.isFalse(copy == event);
		Assert.equals("a", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.isTrue(copy.netStream == stream);

		// A program may dispatch one itself
		monitor.addEventListener("a", function(event:NetMonitorEvent) if (event.netStream == stream) heard++);
		monitor.dispatchEvent(event);
		Assert.equals(1, heard);
	}

	#if (cpp || flash || (js && html5))
	/**
		What nothing else holds goes, which the other targets cannot do.
	**/
	@:timeout(20000)
	public function test_memory(async:Async)
	{
		if (!canCollect())
		{
			Assert.pass("The browser does not let a page collect");
			async.done();
			return;
		}

		// First what the other tests left
		collect(10, function()
		{
			var count = monitor.listStreams().length;
			var held = create();
			createMany();
			collect(10, function()
			{
				// A garbage collector may take a number for the address of one of them
				var left = monitor.listStreams().length - count;
				Assert.isTrue(left >= 1 && left < 6, left + " streams are left");
				Assert.isTrue(has(monitor, held));

				heard = 0;
				listen(monitor, function(_) heard += 100);
				create();
				Assert.isTrue(heard >= 100 && heard < 105, heard + " monitors heard of it");
				async.done();
			});
		});
	}

	// Those of the test alone count, as its monitors may stay
	private var heard:Int = 0;

	private function createMany():Void
	{
		for (i in 0...20)
		{
			new NetMonitor().addEventListener(NetMonitorEvent.NET_STREAM_CREATE, monitor_onCreate);
		}
		for (i in 0...20)
		{
			new NetStream(connection);
		}
		Assert.isTrue(heard > 0);
	}

	private function monitor_onCreate(_):Void
	{
		heard++;
	}

	private static function canCollect():Bool
	{
		#if (js && html5)
		return Reflect.hasField(js.Browser.window, "gc") && Reflect.hasField(js.Browser.window, "WeakRef");
		#else
		return true;
		#end
	}

	private static function collect(times:Int, goOn:Void->Void):Void
	{
		if (times == 0)
		{
			goOn();
			return;
		}

		#if (js && html5)
		untyped js.Browser.window.gc();
		#else
		System.gc();
		#end
		Timer.delay(function() collect(times - 1, goOn), 30);
	}
	#end
}
