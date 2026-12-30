package;

import openfl.display.Sprite;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventPhase;
#if !flash
import openfl.events.EventType;
#end
import openfl.events.IEventDispatcher;
import utest.Assert;
import utest.Test;

@:access(openfl.events.Event)
class EventDispatcherTest extends Test
{
	public function test_new_()
	{
		var dispatcher = new EventDispatcher();

		Assert.notNull(dispatcher);

		var dispatcher2 = new EventDispatcher(dispatcher);

		Assert.notNull(dispatcher2);
	}

	public function test_dispatchEvent_null()
	{
		var dispatcher = new EventDispatcher();
		for (i in 0...2)
		{
			// with a listener, and without any
			try
			{
				dispatcher.dispatchEvent(null);
				Assert.fail();
			}
			catch (e:TypeError)
			{
				Assert.equals(1009, e.errorID);
			}
			dispatcher.addEventListener("event", function(_) {});
		}
	}

	public function test_addEventListener()
	{
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener("event", function(_) {});

		Assert.isTrue(dispatcher.hasEventListener("event"));
	}

	public function test_dispatchEvent()
	{
		// Standard

		var caughtEvent = false;
		var correctPhase = true;
		var dispatcher = new EventDispatcher();

		var listener = function(event)
		{
			caughtEvent = true;
			correctPhase = EventPhase.AT_TARGET == event.eventPhase;
		};

		dispatcher.addEventListener("event", listener);
		var result = dispatcher.dispatchEvent(new Event("event"));
		Assert.isTrue(result);
		Assert.isTrue(caughtEvent);
		Assert.isTrue(correctPhase);

		// Capture is true, but not on display list

		var caughtEvent = false;
		var correctPhase = true;
		var dispatcher = new EventDispatcher();

		var listener = function(event:Event)
		{
			caughtEvent = true;
			// doesn't get called because capture phase
		}

		dispatcher.addEventListener("event", listener, true);
		var result = dispatcher.dispatchEvent(new Event("event"));
		Assert.isTrue(result);
		Assert.isFalse(caughtEvent);

		// First in, first out standard order

		var correctOrder = true;
		var dispatcher = new EventDispatcher();

		var listener = function(_)
		{
			correctOrder = false;
		}

		var listener2 = function(_)
		{
			correctOrder = true;
		}

		dispatcher.addEventListener("event", listener);
		dispatcher.addEventListener("event", listener2);

		Assert.isTrue(correctOrder);

		// Order by priority

		var correctOrder = true;
		var dispatcher = new EventDispatcher();

		var listener = function(_)
		{
			correctOrder = false;
		}

		var listener2 = function(_)
		{
			correctOrder = true;
		}

		dispatcher.addEventListener("event", listener2, false, 10);
		dispatcher.addEventListener("event", listener, false, 20);
		dispatcher.dispatchEvent(new Event("event"));

		Assert.isTrue(correctOrder);

		// Bubbling

		var sprite = new Sprite();
		var sprite2 = new Sprite();

		var spriteEvent = false;
		var sprite2Event = false;

		var listener = function(_)
		{
			spriteEvent = true;
			correctOrder = true;
		}

		var listener2 = function(_)
		{
			sprite2Event = true;
			correctOrder = false;
		}

		sprite.addEventListener("event", listener);
		sprite2.addEventListener("event", listener2);
		sprite.addChild(sprite2);
		sprite2.dispatchEvent(new Event("event"));

		Assert.isFalse(spriteEvent);
		Assert.isTrue(sprite2Event);

		sprite2Event = false;

		sprite2.dispatchEvent(new Event("event", true));

		Assert.isTrue(spriteEvent);
		Assert.isTrue(sprite2Event);
		Assert.isTrue(correctOrder);

		// Capture event bubbling

		var sprite = new Sprite();
		var sprite2 = new Sprite();

		var spriteEvent = false;
		var sprite2Event = false;

		var listener = function(_)
		{
			spriteEvent = true;
			correctOrder = true;
		}

		var listener2 = function(_)
		{
			sprite2Event = true;
			correctOrder = false;
		}

		sprite.addEventListener("event", listener, true);
		sprite2.addEventListener("event", listener2, true);
		sprite.addChild(sprite2);
		sprite2.dispatchEvent(new Event("event"));

		Assert.isTrue(spriteEvent);
		Assert.isFalse(sprite2Event);

		sprite2Event = false;

		sprite2.dispatchEvent(new Event("event", true));

		Assert.isTrue(spriteEvent);
		Assert.isFalse(sprite2Event);
		Assert.isTrue(correctOrder);
	}

	// public function test_hasEventListener() {}

	/**
		Listeners see the object that the dispatcher was made for, and not the dispatcher, as in AIR 32.
	**/
	public function test_new_withTarget()
	{
		var composed = new ComposedDispatcher();
		var targets:Array<Dynamic> = [];
		composed.addEventListener("event", function(event:Event):Void
		{
			targets.push(event.target);
			targets.push(event.currentTarget);
		});

		Assert.isTrue(composed.dispatchEvent(new Event("event")));
		composed.dispatcher.dispatchEvent(new Event("event"));

		Assert.equals(4, targets.length);
		for (target in targets) Assert.isTrue(target == composed);
	}

	public function test_removeEventListener()
	{
		var dispatcher = new EventDispatcher();
		var listener = function(_) {};
		dispatcher.addEventListener("event", listener);
		dispatcher.removeEventListener("event", listener);

		Assert.isFalse(dispatcher.hasEventListener("event"));
	}

	/*public function toString () {



	}*/
	// public function test_willTrigger() {}

	public function testSimpleNestedDispatch()
	{
		var test01aCallCount = 0;
		var o = new EventDispatcher();

		var test01a = function(e:Event):Void
		{
			++test01aCallCount;
			if (test01aCallCount == 1)
			{ // avoid infinite recursion, but we still should get a second call
				o.dispatchEvent(new Event("Test01Event"));
			}
		}

		o.addEventListener("Test01Event", test01a);
		o.dispatchEvent(new Event("Test01Event"));

		Assert.equals(2, test01aCallCount);
	}

	public function testDispatchingRemainsTrue()
	{
		var test02aCallCount = 0;
		var test02Sequence:String = "";
		var o = new EventDispatcher();

		var test02b = function(e:Event):Void
		{
			test02Sequence += "b";
		}

		var test02c = function(e:Event):Void
		{
			test02Sequence += "c";
		}

		var test02a = function(e:Event):Void
		{
			test02Sequence += "a";
			++test02aCallCount;
			if (test02aCallCount == 1)
			{
				test02Sequence += "(";
				o.dispatchEvent(new Event("Test02Event"));
				test02Sequence += ")";

				// dispatching should still be true here, so this shouldn't modify the list we're traversing over
				// ...but it does...
				o.removeEventListener("Test02Event", test02b);
				o.addEventListener("Test02Event", test02c, false, 4);
				o.addEventListener("Test02Event", test02b, false, 5);
			}
		}

		// Test 02: Dispatching goes false too soon.
		// The reset of dispatching at the tail of __dispatchEvent,
		// namely the __dispatching.set (event.type, false); line,
		// is unconditional. Clearly we want to keep dispatching true
		// if we're nested, so we should only unset that if we're the
		// "outermost" dispatcher.
		o.addEventListener("Test02Event", test02a, false, 3);
		o.addEventListener("Test02Event", test02b, false, 2);
		o.addEventListener("Test02Event", test02c, false, 1);
		o.dispatchEvent(new Event("Test02Event"));

		// Assert.equals("a(abc)bc", test02Sequence);
		Assert.equals("a(abc)c", test02Sequence);
	}

	public function test_dispatchEventWithCancelableEventAndPreventDefaultCall()
	{
		var eventType = "myCustomEvent";

		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			Assert.isFalse(event.isDefaultPrevented());
			event.preventDefault();
			Assert.isTrue(event.isDefaultPrevented());
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called second in the AT_TARGET because it was added second.
			Assert.isTrue(event.isDefaultPrevented());
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);

		// not successful because preventDefault() was called
		Assert.isFalse(result);
		Assert.isTrue(event.isDefaultPrevented());
	}

	public function test_dispatchEventWithCancelableEventAndNoPreventDefaultCall()
	{
		var eventType = "myCustomEvent";

		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			Assert.isFalse(event.isDefaultPrevented());
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called second in the AT_TARGET because it was added second.
			Assert.isFalse(event.isDefaultPrevented());
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);

		// successful because preventDefault() was not called
		Assert.isTrue(result);
		Assert.isFalse(event.isDefaultPrevented());
	}

	public function test_dispatchEventWithStopPropagation()
	{
		var eventType = "myCustomEvent";

		var calledListener1 = false;
		var calledListener2 = false;
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			Assert.isFalse(calledListener1);
			Assert.isFalse(calledListener2);
			calledListener1 = true;
			event.stopPropagation();
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// stopPropagation() does not stop the current phase, so this
			// listener will be called.
			// listeners without priority are called in order, so this listener
			// is called second in the AT_TARGET because it was added second.
			Assert.isTrue(calledListener1);
			Assert.isFalse(calledListener2);
			calledListener2 = true;
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);
		// successful because preventDefault() was not called
		Assert.isTrue(result);

		Assert.isTrue(calledListener1);
		Assert.isTrue(calledListener2);
	}

	public function test_dispatchEventWithStopImmediatePropagation()
	{
		var eventType = "myCustomEvent";

		var calledListener1 = false;
		var calledListener2 = false;
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			Assert.isFalse(calledListener1);
			Assert.isFalse(calledListener2);
			calledListener1 = true;
			event.stopImmediatePropagation();
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// stopImmediatePropagation() prevents this listener from being called
			Assert.fail();
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);
		// successful because preventDefault() was not called
		Assert.isTrue(result);

		Assert.isTrue(calledListener1);
		Assert.isFalse(calledListener2);
	}

	public function test_dispatchEventWithPreventDefaultAndStopPropagation()
	{
		var eventType = "myCustomEvent";

		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			event.preventDefault();
			event.stopPropagation();
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);
		// not successful because preventDefault() was called
		Assert.isFalse(result);
	}

	public function test_dispatchEventWithPreventDefaultAndStopImmediatePropagation()
	{
		var eventType = "myCustomEvent";

		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(eventType, function(event:Event):Void
		{
			// listeners without priority are called in order, so this listener
			// is called first in the AT_TARGET because it was added first.
			event.preventDefault();
			event.stopImmediatePropagation();
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
		});
		var event = new Event(eventType, false, true);
		var result = dispatcher.dispatchEvent(event);
		// not successful because preventDefault() was called
		Assert.isFalse(result);
	}

	public function test_redispatchEventFromListener()
	{
		var eventType = "myCustomEvent";

		var event1a:Event = null;
		var event1b:Event = null;
		var event2:Event = null;
		var dispatcher1 = new EventDispatcher();
		var dispatcher2 = new EventDispatcher();
		dispatcher1.addEventListener(eventType, function(event:Event):Void
		{
			event1a = event;
			Assert.isNull(event1b);
			Assert.isNull(event2);

			// set these flags because they need to be cleared when redispatched
			event1a.preventDefault();
			event1a.stopPropagation();
			dispatcher2.dispatchEvent(event1a);
		});
		dispatcher1.addEventListener(eventType, function(event:Event):Void
		{
			event1b = event;
			Assert.equals(event1a, event1b);
			Assert.notNull(event2);
			Assert.notEquals(event2, event1b);

			// this listener is called after the redispatch
			// make sure that no properties were affected by the redispatch
			Assert.equals(eventType, event1b.type);
			Assert.equals(dispatcher1, event1b.target);
			Assert.equals(dispatcher1, event1b.currentTarget);
			Assert.equals(EventPhase.AT_TARGET, event1b.eventPhase);
			Assert.isTrue(event1b.bubbles);
			Assert.isTrue(event1b.cancelable);
			Assert.isTrue(event1b.isDefaultPrevented());
			#if !flash
			Assert.isTrue(event1b.__isCanceled);
			#end
		});
		dispatcher2.addEventListener(eventType, function(event:Event):Void
		{
			event2 = event;

			Assert.notEquals(event1a, event2);
			Assert.isNull(event1b);

			Assert.equals(eventType, event2.type);
			Assert.equals(dispatcher2, event2.target);
			Assert.equals(dispatcher2, event2.currentTarget);
			Assert.equals(EventPhase.AT_TARGET, event2.eventPhase);
			Assert.isTrue(event2.bubbles);
			Assert.isTrue(event2.cancelable);
			Assert.isFalse(event2.isDefaultPrevented());
			#if !flash
			Assert.isFalse(event2.__isCanceled);
			#end
		});
		var event = new Event(eventType, true, true);
		var result = dispatcher1.dispatchEvent(event);
		// the original dispatch is cancelled, so expect false
		// the redispatch is not cancelled, and should not affect the first
		Assert.isFalse(result);

		Assert.notNull(event1a);
		Assert.notNull(event1b);
		Assert.notNull(event2);
	}

	public function test_dispatchEvent_again()
	{
		// Expected values from AIR 32: the event is cloned, so what was stopped or prevented the first time is over
		var dispatchers = ([new EventDispatcher(), new openfl.display.Sprite()] : Array<EventDispatcher>);
		for (event in [new Event("a", true, true), new Event("a", true, true), new NumberEvent(1)])
		{
			var dispatcher = event.cancelable ? dispatchers.pop() : new EventDispatcher();
			var log = [];
			dispatcher.addEventListener(event.type, function(e:Event)
			{
				log.push("x " + e.isDefaultPrevented());
				if (log.length == 1)
				{
					e.preventDefault();
					e.stopImmediatePropagation();
				}
			});
			dispatcher.addEventListener(event.type, function(e:Event) log.push("y"));
			Assert.equals(!event.cancelable, dispatcher.dispatchEvent(event));
			Assert.equals("x false", log.join(","));
			Assert.isTrue(dispatcher.dispatchEvent(event));
			Assert.equals("x false,x false,y", log.join(","));
			// It is the event itself here, not a clone, which tells how it went the last time
			Assert.equals(#if flash event.cancelable #else false #end, event.isDefaultPrevented());
		}

		// Before the first time it counts, and an event that nobody listens for was not dispatched
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener("a", function(e:Event) Assert.isTrue(e.isDefaultPrevented()));
		var event = new Event("a", true, true);
		event.preventDefault();
		Assert.isTrue(new EventDispatcher().dispatchEvent(event));
		Assert.isNull(event.target);
		Assert.isFalse(dispatcher.dispatchEvent(event));
	}

	public function test_dispatchEvent_again_other()
	{
		// The listener of the first dispatcher keeps its event as it was
		var events:Array<Event> = [];
		var first = new EventDispatcher();
		var second = new EventDispatcher();
		first.addEventListener("a", function(e:Event) events.push(e));
		second.addEventListener("a", function(e:Event) events.push(e));
		var event = new Event("a");
		first.dispatchEvent(event);
		second.dispatchEvent(event);
		Assert.isTrue(events[0] == event);
		Assert.equals(#if flash false #else true #end, events[1] == event);
		Assert.isTrue(events[0].target == #if flash first #else second #end);
		Assert.isTrue(events[1].target == second);
	}

	/**
		OpenFL has always dispatched the event itself, unless it is still being
		dispatched. A program may ask it afterwards, and its class may have a
		`clone()` that leaves something out.
	**/
	public function test_dispatchEvent_again_isTheEvent()
	{
		for (dispatcher in ([new EventDispatcher(), new openfl.display.Sprite()] : Array<EventDispatcher>))
		{
			var numbers = [];
			var event = new NumberEvent(4);
			event.isCloned = true;
			dispatcher.addEventListener("number", function(e:NumberEvent) numbers.push(e.number));
			for (i in 0...3)
				dispatcher.dispatchEvent(event);
			Assert.equals(#if flash "4,104,104" #else "4,4,4" #end, numbers.join(","));

			var other = new EventDispatcher();
			dispatcher.addEventListener("a", function(e:Event) {});
			other.addEventListener("a", function(e:Event) e.preventDefault());
			var closing = new Event("a", false, true);
			Assert.isTrue(dispatcher.dispatchEvent(closing));
			Assert.isFalse(other.dispatchEvent(closing));
			Assert.equals(#if flash false #else true #end, closing.isDefaultPrevented());
		}
	}

	#if !flash
	/**
		OpenFL calls the listeners for the mouse or a key in its own way. One of
		them that dispatches the event to others wants to know what they do.
	**/
	public function test_redispatchEvent_ofOpenFL()
	{
		for (useCapture in [false, true])
		{
			var log = [];
			var parent = new openfl.display.Sprite();
			var child = new openfl.display.Sprite();
			var bus = new EventDispatcher();
			parent.addChild(child);
			parent.addEventListener("a", function(e:Event)
			{
				var phase = e.eventPhase;
				e.stopPropagation();
				for (i in 0...2)
					Assert.isFalse(bus.dispatchEvent(e));
				Assert.isTrue(e.target == child);
				Assert.isTrue(e.currentTarget == parent);
				Assert.isTrue(e.eventPhase == phase);
				Assert.isTrue(e.isDefaultPrevented());
				Assert.isTrue(e.__isCanceled);
			}, useCapture);
			parent.addEventListener("a", function(e:Event) log.push("parent"), useCapture);
			bus.addEventListener("a", function(e:Event)
			{
				log.push("bus " + (e.target == bus));
				e.preventDefault();
			});
			bus.addEventListener("a", function(e:Event) log.push("next"));

			var event = new Event("a", true, true);
			@:privateAccess child.__dispatchWithCapture(event);
			Assert.equals("bus true,next,bus true,next,parent", log.join(","));
			Assert.isTrue(event.isDefaultPrevented());
		}
	}
	#end

	public function test_redispatchEvent_phase()
	{
		// An event that comes by while it bubbles or on its way down is at its target in another dispatcher
		for (useCapture in [false, true])
		{
			var log = [];
			var parent = new openfl.display.Sprite();
			var child = new openfl.display.Sprite();
			var other = new EventDispatcher();
			parent.addChild(child);
			parent.addEventListener("a", function(e:Event)
			{
				e.preventDefault();
				log.push(e.eventPhase);
				Assert.isTrue(other.dispatchEvent(e));
				log.push(e.eventPhase);
				Assert.isTrue(e.target == child);
				Assert.isTrue(e.currentTarget == parent);
			}, useCapture);
			other.addEventListener("a", function(e:Event)
			{
				log.push(e.eventPhase);
				Assert.isTrue(e.target == other);
				Assert.isTrue(e.currentTarget == other);
				Assert.isFalse(e.isDefaultPrevented());
			});
			Assert.isFalse(child.dispatchEvent(new Event("a", true, true)));
			var phase = useCapture ? EventPhase.CAPTURING_PHASE : EventPhase.BUBBLING_PHASE;
			Assert.equals([phase, EventPhase.AT_TARGET, phase].join(","), log.join(","));
		}
	}

	#if !flash
	public function test_redispatchEventWithoutClone_state()
	{
		// Flash dispatches a plain Event instead. The listeners that are still to come get the event in the place it was
		var first = new EventDispatcher();
		var second = new EventDispatcher();
		var count = 0;
		first.addEventListener("number", function(event:Event)
		{
			event.stopPropagation();
			second.dispatchEvent(event);
		});
		first.addEventListener("number", function(event:Event)
		{
			count++;
			Assert.isTrue(event.target == first);
			Assert.isTrue(event.currentTarget == first);
			Assert.isTrue(event.__isCanceled);
		});
		second.addEventListener("number", function(event:Event)
		{
			count++;
			Assert.isFalse(event.__isCanceled);
		});
		second.addEventListener("number", function(event:Event) count++);
		first.dispatchEvent(new NumberEvent(1));
		Assert.equals(3, count);
	}

	public function test_redispatchEventWithoutClone_prevented()
	{
		// What the other listeners stop or prevent has always counted for the event
		var first = new EventDispatcher();
		var second = new EventDispatcher();
		first.addEventListener("closing", function(event:Event) second.dispatchEvent(event));
		second.addEventListener("closing", function(event:Event) event.preventDefault());
		Assert.isFalse(first.dispatchEvent(new ClosingEvent()));

		var count = 0;
		first.addEventListener("closing", function(event:Event) count++);
		Assert.isFalse(first.dispatchEvent(new ClosingEvent()));
		Assert.equals(1, count);
		second.addEventListener("closing", function(event:Event) event.stopImmediatePropagation());
		Assert.isFalse(first.dispatchEvent(new ClosingEvent()));
		Assert.equals(1, count);
	}
	#end

	public function test_new_target()
	{
		// The dispatcher that a class has inside is not seen
		var target = new EventDispatcher();
		var dispatcher = new EventDispatcher(target);
		var count = 0;
		dispatcher.addEventListener("a", function(e:Event)
		{
			count++;
			Assert.isTrue(e.target == target);
			Assert.isTrue(e.currentTarget == target);
		});
		dispatcher.dispatchEvent(new Event("a"));
		Assert.equals(1, count);
	}

	public function test_redispatchEventWithoutClone()
	{
		var results:Array<String> = [];
		var target:EventDispatcher = null;
		function hear(event:Event):Void
		{
			var isOwn = #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event, NumberEvent);
			results.push(isOwn + " " + (isOwn ? cast(event, NumberEvent).number : -1) + " " + (event.target == target));
		}

		for (dispatcher in ([new EventDispatcher(), new openfl.display.Sprite()] : Array<EventDispatcher>))
		{
			results = [];
			target = dispatcher;
			dispatcher.addEventListener("number", hear);
			var first = new EventDispatcher();
			first.addEventListener("number", function(event) dispatcher.dispatchEvent(event));
			first.dispatchEvent(new NumberEvent(3));
			// A program that casts the event to its class needs it to be one. Flash dispatches a plain Event
			Assert.equals(#if flash "false -1 true" #else "true 3 true" #end, results.join(","));

			// An event that clones itself is cloned
			results = [];
			var event = new NumberEvent(4);
			event.isCloned = true;
			first.dispatchEvent(event);
			Assert.equals("true 104 true", results.join(","));
		}
	}
}

class ClosingEvent extends Event
{
	public function new()
	{
		super("closing", false, true);
	}
}

class ComposedDispatcher implements IEventDispatcher
{
	public var dispatcher:EventDispatcher;

	public function new()
	{
		dispatcher = new EventDispatcher(this);
	}

	#if flash
	public function addEventListener(type:String, listener:Dynamic->Void, useCapture:Bool = false, priority:Int = 0, useWeakReference:Bool = false):Void
	#else
	public function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0, useWeakReference:Bool = false):Void
	#end
	{
		dispatcher.addEventListener(type, listener, useCapture, priority, useWeakReference);
	}

	#if flash
	public function removeEventListener(type:String, listener:Dynamic->Void, useCapture:Bool = false):Void
	#else
	public function removeEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	#end
	{
		dispatcher.removeEventListener(type, listener, useCapture);
	}

	public function dispatchEvent(event:Event):Bool
	{
		return dispatcher.dispatchEvent(event);
	}

	public function hasEventListener(type:String):Bool
	{
		return dispatcher.hasEventListener(type);
	}

	public function willTrigger(type:String):Bool
	{
		return dispatcher.willTrigger(type);
	}
}

class NumberEvent extends Event
{
	public var isCloned:Bool = false;
	public var number:Int;

	public function new(number:Int)
	{
		super("number");
		this.number = number;
	}

	override public function clone():Event
	{
		return isCloned ? new NumberEvent(number + 100) : super.clone();
	}
}
