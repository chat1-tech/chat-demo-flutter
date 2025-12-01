import 'package:flutter/material.dart';
import 'package:tencent_cloud_chat_common/base/tencent_cloud_chat_theme_widget.dart';
import 'package:tencent_cloud_chat_common/data/theme/color/color_base.dart';
import 'package:tencent_cloud_chat_common/router/tencent_cloud_chat_navigator.dart';
import 'package:tencent_cloud_chat_common/tencent_cloud_chat.dart';
import 'package:tencent_cloud_chat_conversation/tencent_cloud_chat_conversation_builders.dart';
import 'package:tencent_cloud_chat_conversation/widgets/tencent_cloud_chat_conversation_item.dart';

/// Custom conversation list page with search functionality
class CustomConversationWithSearch extends StatefulWidget {
  const CustomConversationWithSearch({Key? key}) : super(key: key);

  @override
  State<CustomConversationWithSearch> createState() =>
      _CustomConversationWithSearchState();
}

class _CustomConversationWithSearchState
    extends State<CustomConversationWithSearch> {
  String _searchQuery = '';
  List<V2TimConversation> _conversations = [];
  bool _isLoading = true;
  V2TimConversationListener? _conversationListener;

  /// Create new chat - show options menu
  void _createNewChat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return TencentCloudChatThemeWidget(
          build: (context, colorTheme, textStyle) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.chat_outlined,
                    color: colorTheme.primaryColor,
                  ),
                  title: Text(
                    'New Chat',
                    style: TextStyle(color: colorTheme.primaryTextColor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    navigateToStartC2CChat(context: context);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.group_add_outlined,
                    color: colorTheme.primaryColor,
                  ),
                  title: Text(
                    'Create Group Chat',
                    style: TextStyle(color: colorTheme.primaryTextColor),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    navigateToStartGroupChat(context: context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Check if conversation matches search criteria
  bool _matchesSearch(V2TimConversation conversation) {
    if (_searchQuery.isEmpty) return true;

    final searchLower = _searchQuery.toLowerCase().trim();
    final showName = conversation.showName?.toLowerCase() ?? '';
    final userID = conversation.userID?.toLowerCase() ?? '';
    final groupID = conversation.groupID?.toLowerCase() ?? '';
    final message = conversation.lastMessage.toString().toLowerCase();

    return showName.contains(searchLower) ||
        userID.contains(searchLower) ||
        groupID.contains(searchLower) ||
        message.contains(searchLower);
  }

  @override
  void initState() {
    super.initState();
    _setupCustomAvatarBuilder();
    _loadConversations();
    _setupConversationListener();
  }

  /// Setup custom avatar builder - rounded square style
  void _setupCustomAvatarBuilder() {
    TencentCloudChat.instance.dataInstance.conversation.conversationBuilder =
        TencentCloudChatConversationBuilders(
      conversationItemAvatarBuilder: (conversation, isOnline) {
        final faceUrl = conversation.faceUrl ?? '';
        return Container(
          width: 48,
          height: 48,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8), // Rounded square
            color: Colors.grey[300],
          ),
          clipBehavior: Clip.antiAlias,
          child: faceUrl.isNotEmpty
              ? Image.network(
                  faceUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.person,
                      size: 28,
                      color: Colors.grey[600],
                    );
                  },
                )
              : Icon(Icons.person, size: 28, color: Colors.grey[600]),
        );
      },
    );
  }

  @override
  void dispose() {
    if (_conversationListener != null) {
      TencentCloudChat.instance.chatSDKInstance.manager
          .getConversationManager()
          .removeConversationListener(listener: _conversationListener);
    }
    super.dispose();
  }

  /// Load conversation list
  void _loadConversations() async {
    // First try to get from cache
    final cachedList =
        TencentCloudChat.instance.dataInstance.conversation.conversationList;
    if (cachedList.isNotEmpty) {
      setState(() {
        _conversations = cachedList;
        _isLoading = false;
      });
      return;
    }

    // If cache is empty, fetch from API
    setState(() => _isLoading = true);

    final result = await TencentCloudChat.instance.chatSDKInstance.manager
        .getConversationManager()
        .getConversationList(count: 100, nextSeq: "0");

    if (result.code == 0 && mounted) {
      setState(() {
        _conversations = result.data?.conversationList ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Setup conversation listener
  void _setupConversationListener() {
    _conversationListener = V2TimConversationListener(
      onConversationChanged: (conversationList) {
        if (mounted) {
          setState(() {
            // Update or add conversations
            for (var newConv in conversationList) {
              final index = _conversations.indexWhere(
                (c) => c.conversationID == newConv.conversationID,
              );
              if (index != -1) {
                _conversations[index] = newConv;
              } else {
                _conversations.insert(0, newConv);
              }
            }
          });
        }
      },
      onNewConversation: (conversationList) {
        if (mounted) {
          setState(() {
            _conversations.insertAll(0, conversationList);
          });
        }
      },
      onConversationDeleted: (conversationIDList) {
        if (mounted) {
          setState(() {
            // Remove deleted conversations from list
            _conversations.removeWhere(
              (conv) => conversationIDList.contains(conv.conversationID),
            );
          });
        }
      },
    );

    TencentCloudChat.instance.chatSDKInstance.manager
        .getConversationManager()
        .addConversationListener(listener: _conversationListener!);
  }

  /// Build conversation list
  Widget _buildConversationList(TencentCloudChatThemeColors colorTheme) {
    // Filter conversations here
    final filteredConversations =
        _conversations.where((conv) => _matchesSearch(conv)).toList();

    if (filteredConversations.isEmpty) {
      return Center(
        child: Text(
          _searchQuery.isEmpty
              ? 'No conversations'
              : 'No matching conversations',
          style: TextStyle(color: colorTheme.secondaryTextColor),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero, // Remove default padding, list sticks to top
      itemCount: filteredConversations.length,
      itemBuilder: (context, index) {
        final conversation = filteredConversations[index];
        return TencentCloudChatConversationItem(
          conversation: conversation,
          isOnline: false,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return TencentCloudChatThemeWidget(
      build: (context, colorTheme, textStyle) => Scaffold(
        backgroundColor: colorTheme.backgroundColor,
        body: Column(
          children: [
            // AppBar - stable, outside builder
            AppBar(
              backgroundColor: colorTheme.appBarBackgroundColor,
              automaticallyImplyLeading: false,
              titleSpacing: 16,
              title: Text(
                'Chat',
                style: TextStyle(
                  color: colorTheme.primaryTextColor,
                  fontSize: 34,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.add,
                    color: colorTheme.primaryColor,
                    size: 28,
                  ),
                  onPressed: () => _createNewChat(context),
                  tooltip: 'New Chat',
                ),
                const SizedBox(width: 8),
              ],
              elevation: 0,
            ),
            // Search bar - stable with key, won't rebuild
            _SearchBarWidget(
              key: const ValueKey('search'),
              onSearchChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              colorTheme: colorTheme,
            ),
            // Conversation list below
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildConversationList(colorTheme),
            ),
          ],
        ),
      ),
    );
  }
}

/// 独立的搜索栏 Widget，维护自己的状态和焦点
class _SearchBarWidget extends StatefulWidget {
  final Function(String) onSearchChanged;
  final TencentCloudChatThemeColors colorTheme;

  const _SearchBarWidget({
    Key? key,
    required this.onSearchChanged,
    required this.colorTheme,
  }) : super(key: key);

  @override
  State<_SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<_SearchBarWidget> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: widget.colorTheme.backgroundColor,
        border: Border(
          bottom: BorderSide(color: widget.colorTheme.dividerColor, width: 0.5),
        ),
      ),
      child: TextField(
        controller: _controller,
        decoration: InputDecoration(
          hintText: 'Search Chats',
          hintStyle: TextStyle(
            color: widget.colorTheme.secondaryTextColor,
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: widget.colorTheme.secondaryTextColor,
            size: 20,
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.cancel,
                    color: widget.colorTheme.secondaryTextColor,
                    size: 20,
                  ),
                  onPressed: () {
                    _controller.clear();
                    widget.onSearchChanged('');
                    setState(() {});
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey[100],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
        ),
        onChanged: (value) {
          widget.onSearchChanged(value);
          setState(() {}); // Update suffixIcon visibility
        },
      ),
    );
  }
}
