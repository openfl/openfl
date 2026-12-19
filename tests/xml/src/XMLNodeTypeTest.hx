package;

import openfl.xml.XMLDocument;
import openfl.xml.XMLNodeType;
import utest.Assert;
import utest.Test;

class XMLNodeTypeTest extends Test
{
	public function test_values()
	{
		// AIR 32 (air-oracle) gives these values
		Assert.equals(1, toUInt(XMLNodeType.ELEMENT_NODE));
		Assert.equals(3, toUInt(XMLNodeType.TEXT_NODE));
		Assert.equals(4, toUInt(XMLNodeType.CDATA_NODE));
		Assert.equals(7, toUInt(XMLNodeType.PROCESSING_INSTRUCTION_NODE));
		Assert.equals(8, toUInt(XMLNodeType.COMMENT_NODE));
		Assert.equals(10, toUInt(XMLNodeType.DOCUMENT_TYPE_NODE));
		Assert.equals(13, toUInt(XMLNodeType.XML_DECLARATION));
	}

	public function test_fromUInt()
	{
		// a node type as Flash gives it, a uint, converts to the constant with that value
		Assert.equals(XMLNodeType.ELEMENT_NODE, fromUInt(1));
		Assert.equals(XMLNodeType.TEXT_NODE, fromUInt(3));
		Assert.equals(XMLNodeType.XML_DECLARATION, fromUInt(13));
		Assert.notEquals(XMLNodeType.ELEMENT_NODE, fromUInt(3));

		// a value that names no constant is kept as it is
		Assert.equals(2, toUInt(fromUInt(2)));

		// AIR 32 (air-oracle): a parsed element's nodeType is 1 and its text's 3
		var document = new XMLDocument("<a>text</a>");
		var element:UInt = toUInt(document.firstChild.nodeType);
		Assert.equals(1, element);
		Assert.equals(XMLNodeType.ELEMENT_NODE, fromUInt(element));
		Assert.equals(XMLNodeType.TEXT_NODE, fromUInt(toUInt(document.firstChild.firstChild.nodeType)));
	}

	private static function fromUInt(value:UInt):XMLNodeType
	{
		#if flash
		return cast value;
		#else
		// the implicit cast is what compiled AS3 code relies on
		var type:XMLNodeType = value;
		return type;
		#end
	}

	private static function toUInt(type:XMLNodeType):UInt
	{
		#if flash
		return cast type;
		#else
		var value:UInt = type;
		return value;
		#end
	}
}
