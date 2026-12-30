package;

import openfl.errors.Error;
import openfl.xml.XMLDocument;
import openfl.xml.XMLNode;
import openfl.xml.XMLNodeType;
import utest.Assert;
import utest.Test;

/**
	What becomes of the nodes when a program changes them. The expected values
	are those of AIR 32.
**/
class XMLNodeTreeTest extends Test
{
	private var node:XMLNode;

	public function setup():Void
	{
		node = make();
	}

	private function element(name:String):XMLNode
	{
		return new XMLNode(XMLNodeType.ELEMENT_NODE, name);
	}

	private function make():XMLNode
	{
		var result = element("p");
		for (name in ["a", "b", "c"])
			result.appendChild(element(name));
		return result;
	}

	// The names of the children, once each of the links between them has been looked at
	private function children(parent:XMLNode):String
	{
		var names = [];
		var before:XMLNode = null;
		var current = parent.firstChild;
		while (current != null)
		{
			names.push(current.nodeName);
			Assert.isTrue(current.parentNode == parent, current.nodeName + " has another parent");
			Assert.isTrue(current.previousSibling == before, "what is before " + current.nodeName);
			Assert.isTrue(parent.childNodes[names.length - 1] == current, "childNodes at " + current.nodeName);
			before = current;
			current = current.nextSibling;
		}
		Assert.isTrue(parent.lastChild == before);
		Assert.equals(names.length, parent.childNodes.length);
		Assert.equals(names.length > 0, parent.hasChildNodes());
		return names.join("");
	}

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (error:Error)
		{
			return error.errorID;
		}
		return 0;
	}

	public function test_insertBefore()
	{
		node.insertBefore(element("x"), node.firstChild);
		Assert.equals("xabc", children(node));
		node.insertBefore(element("y"), node.childNodes[2]);
		Assert.equals("xaybc", children(node));
		node.insertBefore(element("z"), node.lastChild);
		Assert.equals("xaybzc", children(node));
		node.insertBefore(element("w"), null);
		Assert.equals("xaybzcw", children(node));
		Assert.equals("<p><x /><a /><y /><b /><z /><c /><w /></p>", node.toString());
	}

	public function test_insertBefore_ofAnotherParent()
	{
		var other = make();
		node.insertBefore(other.childNodes[1], node.childNodes[1]);
		Assert.equals("abbc", children(node));
		Assert.equals("ac", children(other));
	}

	public function test_insertBefore_errors()
	{
		var other = make();
		Assert.equals(2102, errorID(function() node.insertBefore(null, element("y"))));
		Assert.equals(1009, errorID(function() node.insertBefore(null, node.firstChild)));
		Assert.equals(1009, errorID(function() node.insertBefore(null, null)));
		#if flash
		Assert.equals(2102, errorID(function() node.insertBefore(element("x"), element("y"))));
		Assert.equals(2102, errorID(function() node.insertBefore(other.firstChild, other.lastChild)));
		// Nor can a child be moved this way
		Assert.equals(2102, errorID(function() node.insertBefore(node.lastChild, node.firstChild)));
		Assert.equals(2102, errorID(function() node.insertBefore(node.firstChild, node.lastChild)));
		Assert.equals(2102, errorID(function() node.insertBefore(node.firstChild, node.firstChild)));
		Assert.equals("abc", children(node));
		Assert.equals("abc", children(other));
		#else
		// OpenFL has always carried on: a child is moved, and a node without a place to go only leaves its own
		node.insertBefore(element("x"), element("y"));
		node.insertBefore(other.firstChild, other.lastChild);
		Assert.equals("abc", children(node));
		Assert.equals("bc", children(other));
		node.insertBefore(node.lastChild, node.firstChild);
		Assert.equals("cab", children(node));
		node.insertBefore(node.firstChild, node.lastChild);
		Assert.equals("acb", children(node));
		node.insertBefore(node.firstChild, node.firstChild);
		Assert.equals("cb", children(node));
		#end
	}

	public function test_appendChild()
	{
		// One that is there already stays where it is in Flash. OpenFL has always moved it to the end
		node.appendChild(node.firstChild);
		Assert.equals(#if flash "abc" #else "bca" #end, children(node));
		node.appendChild(node.childNodes[1]);
		Assert.equals(#if flash "abc" #else "bac" #end, children(node));
		node.appendChild(node.lastChild);
		Assert.equals(#if flash "abc" #else "bac" #end, children(node));
		node.insertBefore(node.firstChild, null);
		Assert.equals(#if flash "abc" #else "acb" #end, children(node));

		// A program that turns the list round comes to its end
		node = make();
		#if !flash
		var first = node.firstChild;
		var names = "";
		do
		{
			names += node.firstChild.nodeName;
			node.appendChild(node.firstChild);
		}
		while (node.firstChild != first && names.length < 9);
		Assert.equals("abc", names);
		Assert.equals("abc", children(node));
		#end

		var other = make();
		node.appendChild(other.firstChild);
		Assert.equals("abca", children(node));
		Assert.equals("bc", children(other));
	}

	public function test_appendChild_errors()
	{
		var root = element("r");
		root.appendChild(node);
		var child = node.firstChild;
		Assert.equals(1009, errorID(function() node.appendChild(null)));
		#if flash
		Assert.equals(2103, errorID(function() node.appendChild(node)));
		Assert.equals(2103, errorID(function() child.appendChild(node)));
		Assert.equals(2103, errorID(function() child.appendChild(root)));
		Assert.equals(2103, errorID(function() child.insertBefore(root, null)));
		Assert.equals("abc", children(node));
		Assert.equals("p", children(root));
		#else
		// OpenFL has always carried on, and what comes of it has no end
		Assert.equals(0, errorID(function() child.appendChild(root)));
		Assert.isTrue(root.parentNode == child);
		var alone = element("s");
		Assert.equals(0, errorID(function() alone.appendChild(alone)));
		Assert.isTrue(alone.parentNode == alone);
		#end
	}

	public function test_removeNode()
	{
		var child = node.childNodes[1];
		child.removeNode();
		Assert.equals("ac", children(node));
		Assert.isNull(child.parentNode);
		Assert.isNull(child.previousSibling);
		Assert.isNull(child.nextSibling);
		child.removeNode();
		node.lastChild.removeNode();
		Assert.equals("a", children(node));
		node.lastChild.removeNode();
		Assert.equals("", children(node));
		Assert.equals("<p />", node.toString());
	}

	public function test_childNodes()
	{
		// It is always the same list
		var list = node.childNodes;
		node.appendChild(element("d"));
		node.insertBefore(element("x"), list[1]);
		node.firstChild.removeNode();
		Assert.isTrue(list == node.childNodes);
		Assert.equals("xbcd", children(node));

		// What a program does to it is no change of the node
		list.shift();
		Assert.equals("<p><x /><b /><c /><d /></p>", node.toString());
		node.appendChild(element("e"));
		Assert.equals("bcde", [for (child in node.childNodes) child.nodeName].join(""));
		list.reverse();
		node.lastChild.removeNode();
		Assert.equals("dcb", [for (child in node.childNodes) child.nodeName].join(""));
	}

	public function test_childNodes_afterLinks()
	{
		// The list is made when it is asked for
		node.firstChild.nextSibling = node.lastChild;
		Assert.equals("<p><a /><c /></p>", node.toString());
		Assert.equals(2, node.childNodes.length);
		node = make();
		node.firstChild = null;
		Assert.equals("<p />", node.toString());
		Assert.equals(0, node.childNodes.length);
	}

	public function test_nodeName()
	{
		function names(name:String):Array<String>
		{
			node.nodeName = name;
			return [node.localName, node.prefix];
		}

		Assert.same(["x", ""], names("x"));
		Assert.same(["y", "q"], names("q:y"));
		Assert.same(["y:z", "q"], names("q:y:z"));
		Assert.same(["y", ""], names(":y"));
		Assert.same(["", "q"], names("q:"));
		Assert.same([null, null], names(null));
		Assert.equals("<a /><b /><c />", node.toString());

		var text = new XMLNode(XMLNodeType.TEXT_NODE, "t");
		Assert.isNull(text.localName);
		text.nodeName = "q:y";
		Assert.equals("y", text.localName);
		Assert.equals("q", text.prefix);
		Assert.equals("t", text.toString());
	}

	public function test_nodeName_namespace()
	{
		var root = new XMLDocument("<p:a xmlns:p='u' xmlns='d'><p:b/></p:a>").firstChild;
		Assert.equals("u", root.namespaceURI);
		root.nodeName = "a";
		Assert.equals("d", root.namespaceURI);
		root.firstChild.nodeName = "q:b";
		Assert.isNull(root.firstChild.namespaceURI);
	}

	/**
		A node of what the document held before keeps the document as its parent,
		so Flash doesn't append it again before it is removed.
	**/
	public function test_document_parsedAgain()
	{
		var document = new XMLDocument("<a/><c/>");
		var a = document.firstChild;
		var c = document.lastChild;
		document.parseXML("<b/>");
		Assert.equals("<b />", document.toString());
		Assert.equals(1, document.childNodes.length);
		Assert.isTrue(a.parentNode == document);
		Assert.isTrue(a.nextSibling == c && c.previousSibling == a);

		document.appendChild(a);
		#if flash
		Assert.equals("<b />", document.toString());
		Assert.equals(1, document.childNodes.length);
		Assert.isTrue(document.firstChild == document.lastChild);
		#else
		Assert.equals("<b /><a />", document.toString());
		Assert.equals(2, document.childNodes.length);
		Assert.isTrue(document.firstChild.nextSibling == a && document.lastChild == a);
		#end

		// In another document it is one node
		var other = new XMLDocument();
		other.appendChild(c);
		Assert.equals("<c />", other.toString());
		Assert.isTrue(c.parentNode == other);
		Assert.isNull(c.previousSibling);
		Assert.isNull(a.nextSibling);
	}

	public function test_attributes_null()
	{
		node = element("a");
		node.attributes.b = 1;
		node.attributes = null;
		Assert.notNull(node.attributes);
		Assert.equals("<a />", node.toString());
		node.attributes.c = 2;
		Assert.equals("<a c=\"2\" />", node.toString());
	}

	public function test_namespaces_null()
	{
		Assert.isNull(new XMLDocument("<a b='1' xmlns:p='u'><c/></a>").firstChild.firstChild.getNamespaceForPrefix(null));
		Assert.equals(1009, errorID(function() new XMLDocument("<a xmlns='1'/>").firstChild.getNamespaceForPrefix(null)));
		Assert.isNull(new XMLDocument("<a xmlns='1'/>").firstChild.getPrefixForNamespace(null));

		node = element("a");
		node.attributes.xmlns = 5;
		Assert.equals("5", node.namespaceURI);
		Assert.equals("", node.getPrefixForNamespace("5"));
		node.attributes.xmlns = null;
		Assert.isNull(node.namespaceURI);
	}

	public function test_document()
	{
		var document = new XMLDocument("<?xml v?><a/><b/><c/>");
		document.firstChild.nextSibling = document.lastChild;
		Assert.equals("<?xml v?><a /><c />", document.toString());
		document.firstChild = document.lastChild;
		Assert.equals("<?xml v?><c />", document.toString());
		document.firstChild = null;
		Assert.equals("<?xml v?><>", document.toString());

		// A copy is a plain node, without a tag of its own
		Assert.equals("<a>t</a><b />", new XMLDocument("<a>t</a><b/>").cloneNode(true).toString());
	}
}
