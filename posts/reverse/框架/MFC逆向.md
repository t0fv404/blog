BV1MFM2zEEGR BV1U94y1D7B4
https://www.pediy.com/kssd/pediy12/120058.html
https://www.cnblogs.com/hetianlab/p/18359283
xspy

mfc的触发是封装了一个个控件id和回调函数的结构体，我觉得逆向的话还是照着第二个视频思路比较好。
不过没有xspy也可以做，毕竟id号是唯一值，可以直接搜索id号找映射表。 

大概原理，它在创建gui时有两个情况，一个是动态创建，一个是静态创建。比如我们的主dialog就是在`InitInstance`静态创建，还有许多控件，小窗口，它就是动态创建，这些动态创建的东西，它会在`CRuntimeClass`结构体中存放，这是继承自`CObject`这个父类（最高父类），这是获取类关系和函重要方式。

```cpp
struct CRuntimeClass {
    LPCSTR lpszClassName;       // 类名（如 "CMFCDlg"）
    int nObjectSize;            // 类实例大小（正数）
    UINT wSchema;               // 通常为 0xFFFF（MFC 标记）
    CObject* (*pfnCreateObject)();  // 动态创建函数（可能为 NULL）
    CRuntimeClass* pBaseClass;  // 基类的 CRuntimeClass 指针（如 CDialog）
    // ... 其他成员 ...
    const AFX_MSGMAP* (*m_pfnGetBaseMessageMap)();  // 关键：获取消息映射的函数
};

```
另外稍微讲讲为什么要这样做：
简单说，它解决了两个核心问题：
1. 运行时类型识别（RTTI）：C++ 原生 RTTI 功能有限，MFC 靠 CRuntimeClass 能更灵活地判断 “某个对象到底属于哪个类”。比如程序拿到一个窗口对象，通过它的 classXXX（CRuntimeClass 变量），能快速确认 “这是 CMyDialog 类的对象，不是 CDialog 类的”，进而执行对应类的逻辑。
2. 动态创建对象：MFC 很多场景需要 “根据类名动态造对象”，比如打开文档时，程序知道要创建 “CMyDoc” 类的文档对象，就通过 CRuntimeClass 里的 pfnCreateObject 函数指针，直接调用创建函数生成对象，不用写死 “new CMyDoc ()`” 这种固定代码，让框架更灵活可扩展。

当然这个是关于类的东西，核心还是消息驱动
```cpp
struct AFX_MSGMAP_ENTRY
{
    UINT nMessage;       // 消息ID（如 WM_COMMAND、WM_PAINT）
    UINT nCode;          // 通知码（如 BN_CLICKED 用于按钮）
    UINT nID;            // 控件ID（如 IDOK、IDCANCEL）
    UINT nLastID;        // 用于范围匹配（通常与nID相同）
    UINT nSig;           // 消息处理函数的签名（决定参数类型）
    AFX_PMSG pfn;        // 消息处理函数的指针
};
```
这个要么通过RTTI获取，要么直接找函数。
如果是动调，可以通过GetMessageMap获得消息图，或者api调试法。
最麻烦的就是那种有主对话框，没有RTTI，还要找`InitInstance`就比较麻烦。