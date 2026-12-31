package openfl.events;

#if !flash
import openfl.errors.TypeError;

/**
	The EventDispatcher class is the base class for all classes that dispatch
	events. The EventDispatcher class implements the IEventDispatcher interface
	and is the base class for the DisplayObject class. The EventDispatcher
	class allows any object on the display list to be an event target and as
	such, to use the methods of the IEventDispatcher interface.

	Event targets are an important part of the OpenFL event model. The event
	target serves as the focal point for how events flow through the display
	list hierarchy. When an event such as a mouse click or a keypress occurs,
	the OpenFL application dispatches an event object into the event flow fro
	the root of the display list. The event object then makes its way through
	the display list until it reaches the event target, at which point it begins
	its return trip through the display list. This round-trip journey to the
	event target is conceptually divided into three phases: the capture phase
	comprises the journey from the root to the last node before the event
	target's node, the target phase comprises only the event target node, and
	the bubbling phase comprises any subsequent nodes encountered on the return
	trip to the root of the display list.

	In general, the easiest way for a user-defined class to gain event
	dispatching capabilities is to extend EventDispatcher. If this is
	impossible (that is, if the class is already extending another class), you
	can instead implement the IEventDispatcher interface, create an
	EventDispatcher member, and write simple hooks to route calls into the
	aggregated EventDispatcher.

	@event activate   [broadcast event] Dispatched when the OpenFL application
					  gains operating system focus and becomes
					  active. This event is a broadcast event, which means that
					  it is dispatched by all EventDispatcher objects with a
					  listener registered for this event. For more information
					  about broadcast events, see the DisplayObject class.
	@event deactivate [broadcast event] Dispatched when the OpenFL application
					  loses operating system focus and is becoming
					  inactive. This event is a broadcast event, which means
					  that it is dispatched by all EventDispatcher objects with
					  a listener registered for this event. For more
					  information about broadcast events, see the DisplayObject
					  class.

	@see [Basics of handling events](https://books.openfl.org/openfl-developers-guide/handling-events/basics-of-handling-events.html)
	@see [The event flow](https://books.openfl.org/openfl-developers-guide/handling-events/the-event-flow.html)
	@see [Event objects](https://books.openfl.org/openfl-developers-guide/handling-events/event-objects.html)
	@see [Event listeners](https://books.openfl.org/openfl-developers-guide/handling-events/event-listeners.html)
	@see [Handling events for display objects](https://books.openfl.org/openfl-developers-guide/display-programming/working-with-display-objects/handling-events-for-display-objects.html)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.Stage)
@:access(openfl.events.Event)
@:access(openfl.events.UncaughtErrorEvents)
class EventDispatcher implements IEventDispatcher
{
	@:noCompletion private var __eventMap:Map<String, Array<Listener>>;
	@:noCompletion private var __iterators:Map<String, Array<DispatchIterator>>;
	@:noCompletion private var __targetDispatcher:IEventDispatcher;

	/**
		Aggregates an instance of the EventDispatcher class.

		The EventDispatcher class is generally used as a base class, which
		means that most developers do not need to use this constructor function.
		However, advanced developers who are implementing the IEventDispatcher
		interface need to use this constructor. If you are unable to extend the
		EventDispatcher class and must instead implement the IEventDispatcher
		interface, use this constructor to aggregate an instance of the
		EventDispatcher class.

		@param target The target object for events dispatched to the
					  EventDispatcher object. This parameter is used when the
					  EventDispatcher instance is aggregated by a class that
					  implements IEventDispatcher; it is necessary so that the
					  containing object can be the target for events. Do not use
					  this parameter in simple cases in which a class extends
					  EventDispatcher.
	**/
	public function new(target:IEventDispatcher = null):Void
	{
		if (target != null)
		{
			__targetDispatcher = target;
		}
	}

	/**
		Registers an event listener object with an EventDispatcher object so that
		the listener receives notification of an event. You can register event
		listeners on all nodes in the display list for a specific type of event,
		phase, and priority.

		After you successfully register an event listener, you cannot change
		its priority through additional calls to `addEventListener()`.
		To change a listener's priority, you must first call
		`removeListener()`. Then you can register the listener again
		with the new priority level.

		Keep in mind that after the listener is registered, subsequent calls to
		`addEventListener()` with a different `type` or
		`useCapture` value result in the creation of a separate
		listener registration. For example, if you first register a listener with
		`useCapture` set to `true`, it listens only during
		the capture phase. If you call `addEventListener()` again using
		the same listener object, but with `useCapture` set to
		`false`, you have two separate listeners: one that listens
		during the capture phase and another that listens during the target and
		bubbling phases.

		You cannot register an event listener for only the target phase or the
		bubbling phase. Those phases are coupled during registration because
		bubbling applies only to the ancestors of the target node.

		If you no longer need an event listener, remove it by calling
		`removeEventListener()`, or memory problems could result. Event
		listeners are not automatically removed from memory because the garbage
		collector does not remove the listener as long as the dispatching object
		exists (unless the `useWeakReference` parameter is set to
		`true`).

		Copying an EventDispatcher instance does not copy the event listeners
		attached to it.(If your newly created node needs an event listener, you
		must attach the listener after creating the node.) However, if you move an
		EventDispatcher instance, the event listeners attached to it move along
		with it.

		If the event listener is being registered on a node while an event is
		being processed on this node, the event listener is not triggered during
		the current phase but can be triggered during a later phase in the event
		flow, such as the bubbling phase.

		If an event listener is removed from a node while an event is being
		processed on the node, it is still triggered by the current actions. After
		it is removed, the event listener is never invoked again (unless
		registered again for future processing).

		@param type             The type of event.
		@param useCapture       Determines whether the listener works in the
								capture phase or the target and bubbling phases.
								If `useCapture` is set to
								`true`, the listener processes the
								event only during the capture phase and not in the
								target or bubbling phase. If
								`useCapture` is `false`, the
								listener processes the event only during the
								target or bubbling phase. To listen for the event
								in all three phases, call
								`addEventListener` twice, once with
								`useCapture` set to `true`,
								then again with `useCapture` set to
								`false`.
		@param priority         The priority level of the event listener. The
								priority is designated by a signed 32-bit integer.
								The higher the number, the higher the priority.
								All listeners with priority _n_ are processed
								before listeners of priority _n_-1. If two or
								more listeners share the same priority, they are
								processed in the order in which they were added.
								The default priority is 0.
		@param useWeakReference Determines whether the reference to the listener
								is strong or weak. A strong reference (the
								default) prevents your listener from being
								garbage-collected. A weak reference does not.

								Class-level member functions are not subject to
								garbage collection, so you can set
								`useWeakReference` to `true`
								for class-level member functions without
								subjecting them to garbage collection. If you set
								`useWeakReference` to `true`
								for a listener that is a nested inner function,
								the function will be garbage-collected and no
								longer persistent. If you create references to the
								inner function (save it in another variable) then
								it is not garbage-collected and stays
								persistent.

								Weak reference support is limited to html5 and
								flash/air. On other targets, this parameter is
								ignored, and the reference will be strong instead.
		@throws ArgumentError The `listener` specified is not a
							  function.
	**/
	public function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0, useWeakReference:Bool = false):Void
	{
		if (listener == null) return;

		if (__eventMap == null)
		{
			__eventMap = new Map();
			__iterators = new Map();
		}

		if (!__eventMap.exists(type))
		{
			var list = new Array<Listener>();
			list.push(new Listener(listener, useCapture, priority, useWeakReference));
			__eventMap.set(type, list);
		}
		else
		{
			var list = __eventMap.get(type);

			for (i in 0...list.length)
			{
				if (list[i].match(listener, useCapture)) return;
			}

			var iterators = __iterators.get(type);
			if (iterators != null)
			{
				for (iterator in iterators)
				{
					if (iterator.active)
					{
						iterator.copy();
					}
				}
			}

			__addListenerByPriority(list, new Listener(listener, useCapture, priority, useWeakReference));
		}
	}

	/**
		Dispatches an event into the event flow. The event target is the
		EventDispatcher object upon which the `dispatchEvent()` method
		is called.

		@param event The Event object that is dispatched into the event flow. If
					 the event is being redispatched, a clone of the event is
					 created automatically. After an event is dispatched, its
					 `target` property cannot be changed, so you must
					 create a new copy of the event for redispatching to work.
		@return A value of `true` if the event was successfully
				dispatched. A value of `false` indicates failure or
				that `preventDefault()` was called on the event.
		@throws Error The event dispatch recursion limit has been reached.
	**/
	public function dispatchEvent(event:Event):Bool
	{
		if (event == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}

		// an event that nobody listens for stays as it is
		if (__eventMap == null || !__eventMap.exists(event.type)) return true;

		if (event.__dispatching)
		{
			// if the event is already dispatching, it may still need to be
			// passed to more of the original listeners. to redispatch without
			// affecting the state of the event object that is passed those
			// remaining original listeners, we need to create a clone that has
			// its own distinct state.
			var clone = event.__cloneToRedispatch();
			return clone == event ? __redispatchEvent(event) : __dispatchEventToTarget(clone);
		}

		// One of OpenFL's own, such as that of a key, on its way through the display list
		if (event.__isHeard) return __redispatchEvent(event);

		event.__startAnew();
		return __dispatchEventToTarget(event);
	}

	/**
		Checks whether the EventDispatcher object has any listeners registered for
		a specific type of event. This allows you to determine where an
		EventDispatcher object has altered handling of an event type in the event
		flow hierarchy. To determine whether a specific event type actually
		triggers an event listener, use `willTrigger()`.

		The difference between `hasEventListener()` and
		`willTrigger()` is that `hasEventListener()`
		examines only the object to which it belongs, whereas
		`willTrigger()` examines the entire event flow for the event
		specified by the `type` parameter.

		When `hasEventListener()` is called from a LoaderInfo
		object, only the listeners that the caller can access are considered.

		@param type The type of event.
		@return A value of `true` if a listener of the specified type
				is registered; `false` otherwise.
	**/
	public function hasEventListener(type:String):Bool
	{
		if (__eventMap == null) return false;

		return __eventMap.exists(type);
	}

	/**
		Removes a listener from the EventDispatcher object. If there is no
		matching listener registered with the EventDispatcher object, a call to
		this method has no effect.

		@param type       The type of event.
		@param useCapture Specifies whether the listener was registered for the
						  capture phase or the target and bubbling phases. If the
						  listener was registered for both the capture phase and
						  the target and bubbling phases, two calls to
						  `removeEventListener()` are required to
						  remove both, one call with `useCapture()` set
						  to `true`, and another call with
						  `useCapture()` set to `false`.
	**/
	public function removeEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		if (__eventMap == null || listener == null) return;

		var list = __eventMap.get(type);
		if (list == null) return;

		var iterators = __iterators.get(type);

		for (i in 0...list.length)
		{
			if (list[i].match(listener, useCapture))
			{
				if (iterators != null)
				{
					for (iterator in iterators)
					{
						iterator.remove(list[i], i);
					}
				}

				list.splice(i, 1);
				break;
			}
		}

		if (list.length == 0)
		{
			__eventMap.remove(type);
			__iterators.remove(type);
		}
	}

	public function toString():String
	{
		var full = Type.getClassName(Type.getClass(this));
		var short = full.split(".").pop();
		return "[object " + short + "]";
	}

	/**
		Checks whether an event listener is registered with this EventDispatcher
		object or any of its ancestors for the specified event type. This method
		returns `true` if an event listener is triggered during any
		phase of the event flow when an event of the specified type is dispatched
		to this EventDispatcher object or any of its descendants.

		The difference between the `hasEventListener()` and the
		`willTrigger()` methods is that `hasEventListener()`
		examines only the object to which it belongs, whereas the
		`willTrigger()` method examines the entire event flow for the
		event specified by the `type` parameter.

		When `willTrigger()` is called from a LoaderInfo object,
		only the listeners that the caller can access are considered.

		@param type The type of event.
		@return A value of `true` if a listener of the specified type
				will be triggered; `false` otherwise.
	**/
	public function willTrigger(type:String):Bool
	{
		return hasEventListener(type);
	}

	@:noCompletion private function __dispatchEventToTarget(event:Event):Bool
	{
		event.__dispatching = true;
		event.target = __targetDispatcher != null ? __targetDispatcher : this;
		// a clone has the phase of the original
		event.eventPhase = EventPhase.AT_TARGET;

		var result = __dispatchEvent(event);
		event.__dispatching = false;
		event.__wasDispatched = true;
		return result;
	}

	// For an event that has listeners to come, and is dispatched to others itself. Whether it was stopped is no matter to
	// them, but what they stop or prevent has always counted for the event.
	@:noCompletion private function __redispatchEvent(event:Event):Bool
	{
		var target = event.target;
		var currentTarget = event.currentTarget;
		var eventPhase = event.eventPhase;
		var isCanceled = event.__isCanceled;
		var isCanceledNow = event.__isCanceledNow;
		var dispatching = event.__dispatching;

		event.__isCanceled = false;
		event.__isCanceledNow = false;

		var result = __dispatchEventToTarget(event);

		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		if (isCanceled) event.__isCanceled = true;
		if (isCanceledNow) event.__isCanceledNow = true;
		event.__dispatching = dispatching;
		return result;
	}

	@:noCompletion private function __dispatchEvent(event:Event):Bool
	{
		if (__eventMap == null || event == null) return true;

		var type = event.type;

		var list = __eventMap.get(type);
		if (list == null) return true;

		if (event.target == null)
		{
			if (__targetDispatcher != null)
			{
				event.target = __targetDispatcher;
			}
			else
			{
				event.target = this;
			}
		}

		event.currentTarget = __targetDispatcher != null ? __targetDispatcher : this;

		var capture = (event.eventPhase == EventPhase.CAPTURING_PHASE);

		var iterators = __iterators.get(type);
		if (iterators == null)
		{
			// if this is the first time dispatching this event type,
			// we won't have created any iterators yet
			iterators = [new DispatchIterator(list)];
			__iterators.set(type, iterators);
		}
		var iterator = iterators[0];

		if (iterator.active)
		{
			iterator = new DispatchIterator(list);
			iterators.push(iterator);
		}

		iterator.start();
		var wasHeard = event.__isHeard;
		event.__isHeard = true;

		for (listener in iterator)
		{
			if (listener == null) continue;

			if (listener.useCapture == capture)
			{
				#if (js && html5)
				if (listener.useWeakReference && listener.weakRefCallback != null)
				{
					var weakCallback = listener.weakRefCallback.deref();
					if (weakCallback == null)
					{
						// a weakly referenced callback was garbage collected
						var indexToRemove = iterator.index - 1;
						list.splice(indexToRemove, 1);
						iterator.remove(listener, indexToRemove);
					}
					else if (Lib.current != null && Lib.current.stage != null && Lib.current.stage.__uncaughtErrorEvents.__enabled)
					{
						try
						{
							weakCallback(event);
						}
						catch (e:Dynamic)
						{
							if (!(event is UncaughtErrorEvent))
							{
								Lib.current.stage.__handleError(e);
							}
						}
					}
					else
					{
						weakCallback(event);
					}
				}
				else if (Lib.current != null && Lib.current.stage != null && Lib.current.stage.__uncaughtErrorEvents.__enabled)
				{
					try
					{
						listener.callback(event);
					}
					catch (e:Dynamic)
					{
						if (!(event is UncaughtErrorEvent))
						{
							Lib.current.stage.__handleError(e);
						}
					}
				}
				else
				{
					listener.callback(event);
				}
				#else
				if (Lib.current != null && Lib.current.stage != null && Lib.current.stage.__uncaughtErrorEvents.__enabled)
				{
					try
					{
						listener.callback(event);
					}
					catch (e:Dynamic)
					{
						if (!(event is UncaughtErrorEvent))
						{
							Lib.current.stage.__handleError(e);
						}
					}
				}
				else
				{
					listener.callback(event);
				}
				#end

				if (event.__isCanceledNow)
				{
					break;
				}
			}
		}

		event.__isHeard = wasHeard;
		iterator.stop();

		if (iterator != iterators[0])
		{
			iterators.remove(iterator);
		}
		else
		{
			iterator.reset(list);
		}

		return !event.__preventDefault;
	}

	@:noCompletion private function __removeAllListeners():Void
	{
		__eventMap = null;
		__iterators = null;
	}

	@:noCompletion private function __addListenerByPriority(list:Array<Listener>, listener:Listener):Void
	{
		var numElements:Int = list.length;
		var addAtPosition:Int = numElements;

		for (i in 0...numElements)
		{
			if (list[i].priority < listener.priority)
			{
				addAtPosition = i;

				break;
			}
		}

		list.insert(addAtPosition, listener);
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:dox(hide) private class DispatchIterator
{
	public var active:Bool;
	public var index(default, null):Int;

	@:noCompletion private var isCopy:Bool;
	@:noCompletion private var list:Array<Listener>;

	public function new(list:Array<Listener>)
	{
		active = false;
		reset(list);
	}

	public function copy():Void
	{
		if (!isCopy)
		{
			list = list.copy();
			isCopy = true;
		}
	}

	public function hasNext():Bool
	{
		return index < list.length;
	}

	public function next():Listener
	{
		return list[index++];
	}

	public function remove(listener:Listener, listIndex:Int):Void
	{
		if (active)
		{
			if (!isCopy)
			{
				if (listIndex < index)
				{
					index--;
				}
			}
			else
			{
				for (i in index...list.length)
				{
					if (list[i] == listener)
					{
						list.splice(i, 1);
						break;
					}
				}
			}
		}
	}

	public function reset(list:Array<Listener>):Void
	{
		this.list = list;

		isCopy = false;
		index = 0;
	}

	public function start():Void
	{
		active = true;
	}

	public function stop():Void
	{
		active = false;
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
private class Listener
{
	public var callback:Dynamic->Void;
	#if (js && html5)
	public var weakRefCallback:Dynamic;

	private static var supportsWeakReference:Bool = Reflect.hasField(js.Lib.global, "WeakRef");
	#end

	public var priority:Int;
	public var useCapture:Bool;
	public var useWeakReference:Bool;

	public function new(callback:Dynamic->Void, useCapture:Bool, priority:Int, useWeakReference:Bool)
	{
		#if (js && html5)
		if (useWeakReference && supportsWeakReference)
		{
			#if haxe4
			this.weakRefCallback = untyped js.Syntax.code("new WeakRef({0})", callback);
			#else
			this.weakRefCallback = untyped __js__("new WeakRef")(callback);
			#end
		}
		else
		{
			this.callback = callback;
		}
		#else
		this.callback = callback;
		#end
		this.useCapture = useCapture;
		this.priority = priority;
		this.useWeakReference = useWeakReference;
	}

	public function match(callback:Dynamic->Void, useCapture:Bool):Bool
	{
		var resolvedCallback = this.callback;
		#if (js && html5)
		if (weakRefCallback != null)
		{
			resolvedCallback = weakRefCallback.deref();
			if (resolvedCallback == null)
			{
				return false;
			}
		}
		#end
		#if hl // https://github.com/HaxeFoundation/hashlink/issues/301
		return ((Reflect.compareMethods(resolvedCallback, callback) || Reflect.compare(resolvedCallback, callback) == 0)
			&& this.useCapture == useCapture);
		#else
		return (Reflect.compareMethods(resolvedCallback, callback) && this.useCapture == useCapture);
		#end
	}
}
#else
typedef EventDispatcher = flash.events.EventDispatcher;
#end
