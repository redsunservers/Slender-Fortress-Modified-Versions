GlobalForward g_OnVoteStart;
GlobalForward g_OnVoteCheck;
PrivateForward g_VoteCallback;
Menu g_VoteMenu;
int g_VoteId;
int g_VoteOptionCount;
any g_VoteData;

void Votes_Initialize()
{
	g_OnVoteStart = new GlobalForward("SF2_OnVoteStart", ET_Hook, Param_Cell, Param_String, Param_Cell, Param_Cell);
	g_OnVoteCheck = new GlobalForward("SF2_OnVoteCheck", ET_Hook);
	CreateNative("SF2_CompleteVote", Native_CompleteVote);
}

bool Votes_IsOngoing()
{
	if (g_VoteCallback != null || IsVoteInProgress())
		return true;

	Action result;
	Call_StartForward(g_OnVoteCheck);
	Call_Finish(result);
	return result >= Plugin_Handled;
}

bool Votes_Start(const char[] title, ArrayList options, Function callback, int duration, any data = 0)
{
	if (Votes_IsOngoing() || options.Length < 2)
		return false;

	g_VoteId++;
	g_VoteOptionCount = options.Length;
	g_VoteData = data;
	g_VoteCallback = new PrivateForward(ET_Ignore, Param_Cell, Param_Cell, Param_Cell);
	g_VoteCallback.AddFunction(null, callback);

	Action result;
	Call_StartForward(g_OnVoteStart);
	Call_PushCell(g_VoteId);
	Call_PushString(title);
	Call_PushCell(options);
	Call_PushCell(duration);
	Call_Finish(result);
	if (result == Plugin_Handled)
		return true;
	if (result >= Plugin_Stop)
	{
		delete g_VoteCallback;
		return false;
	}

	g_VoteMenu = new Menu(Votes_MenuHandler);
	g_VoteMenu.SetTitle("%s", title);
	g_VoteMenu.ExitButton = false;
	char option[128], index[12];
	for (int i = 0; i < options.Length; i++)
	{
		options.GetString(i, option, sizeof(option));
		IntToString(i, index, sizeof(index));
		g_VoteMenu.AddItem(index, option);
	}
	if (g_VoteMenu.DisplayVoteToAll(duration))
		return true;

	delete g_VoteMenu;
	delete g_VoteCallback;
	return false;
}

void Votes_Reset()
{
	delete g_VoteCallback;
	if (g_VoteMenu != null && IsVoteInProgress())
		CancelVote();
}

void Votes_Complete(int voteId, int winner, int totalVotes)
{
	if (voteId != g_VoteId || g_VoteCallback == null)
		return;
	if (winner < -1 || winner >= g_VoteOptionCount || totalVotes < 0)
		return;

	PrivateForward callback = g_VoteCallback;
	g_VoteCallback = null;
	Call_StartForward(callback);
	Call_PushCell(winner);
	Call_PushCell(totalVotes);
	Call_PushCell(g_VoteData);
	Call_Finish();
	delete callback;
}

public any Native_CompleteVote(Handle plugin, int numParams)
{
	Votes_Complete(GetNativeCell(1), GetNativeCell(2), GetNativeCell(3));
	return 0;
}

public int Votes_MenuHandler(Menu menu, MenuAction action, int param1, int param2)
{
	if (action == MenuAction_VoteEnd)
	{
		int votes, totalVotes;
		GetMenuVoteInfo(param2, votes, totalVotes);
		Votes_Complete(g_VoteId, param1, totalVotes);
	}
	else if (action == MenuAction_VoteCancel)
	{
		Votes_Complete(g_VoteId, -1, 0);
	}
	else if (action == MenuAction_End)
	{
		if (g_VoteMenu == menu)
			g_VoteMenu = null;
		delete menu;
	}
	return 0;
}
