#include <iostream>
#include <vector>
#include <stack>
#include <string>
#include <fstream>
#include <algorithm>
#include <memory>

using namespace std;

int globalId = 0;
ofstream file("LogTasks.txt", ios::app);

class Task {
public:
    int id;
    string name;
    short priority;
    string status;

    Task(string name = "Unnamed task", short priority = 3, string status = "Default") {
        this->name = name;
        this->priority = priority;
        this->status = status;
        this->id = ++globalId;
    }

    bool operator ==(const Task& other) const {
        return id == other.id;
    }
};

class TaskM {
private:
    vector<Task> tasks;
public:
    void deleteTask(const Task& task) {
        auto it = find(tasks.begin(), tasks.end(), task);
        if (it != tasks.end()) tasks.erase(it);
    }

    void addTask(const Task& task) {
        tasks.push_back(task);
    }
};

class Command {
public:
    virtual void execute() = 0;
    virtual void undo() = 0;
    virtual string show() = 0;
    virtual Task getTask() = 0;
    virtual ~Command() = default;
};

class AddTaskCom : public Command {
private:
    TaskM* manager;
    Task task;
public:
    AddTaskCom(TaskM* obj, Task t) : manager(obj), task(t) {}
    
    void execute() override { manager->addTask(task); }
    void undo() override { manager->deleteTask(task); }
    
    string show() override {
        return to_string(task.id) + ", " + task.name + ", " + task.status + ", " + to_string(task.priority);
    }
    
    Task getTask() override { return task; }
};

class ComManager {
private:
    stack<shared_ptr<Command>> undoS;
    stack<shared_ptr<Command>> redoS;

    void printStack(stack<shared_ptr<Command>> s, int p = -1, string st = "") {
        while (!s.empty()) {
            Task t = s.top()->getTask();
            bool pMatch = (p == -1 || t.priority == p);
            bool sMatch = (st == "" || t.status == st);
            
            if (pMatch && sMatch) {
                cout << s.top()->show() << " | ";
            }
            s.pop();
        }
    }

public:
    void executeCom(shared_ptr<Command> command) {
        command->execute();
        undoS.push(command);
        while(!redoS.empty()) redoS.pop();
    }

    void undo() {
        if (undoS.empty()) return;
        auto cmd = undoS.top();
        undoS.pop();
        cmd->undo();
        redoS.push(cmd);
        file << "undo, ";
    }

    void redo() {
        if (redoS.empty()) return;
        auto cmd = redoS.top();
        redoS.pop();
        cmd->execute();
        undoS.push(cmd);
        file << "redo, ";
    }

    void show() {
        cout << "undoS: "; printStack(undoS); cout << endl;
        cout << "redoS: "; printStack(redoS); cout << endl;
        cout << "--------------------------------------------------" << endl;
        file << "show, ";
    }

    void showFilteredPriority(int p) {
        cout << "Filtered Priority (" << p << "):" << endl;
        cout << "undoS: "; printStack(undoS, p); cout << endl;
        cout << "redoS: "; printStack(redoS, p); cout << endl;
        file << "showFilteredPriority, ";
    }

    void showFilteredStatus(string s) {
        cout << "Filtered Status (" << s << "):" << endl;
        cout << "undoS: "; printStack(undoS, -1, s); cout << endl;
        cout << "redoS: "; printStack(redoS, -1, s); cout << endl;
        file << "showFilteredStatus, ";
    }
};

int main() {
    if (!file.is_open()) return 1;

    TaskM space;
    ComManager manager;

    manager.executeCom(make_shared<AddTaskCom>(&space, Task("Wake up", 1, "Done")));
    manager.executeCom(make_shared<AddTaskCom>(&space, Task("Coffee", 2, "Not done")));
    manager.executeCom(make_shared<AddTaskCom>(&space, Task("Teeth", 3, "Not done")));

    manager.show();
    manager.undo();
    manager.show();

    manager.showFilteredPriority(3);
    manager.showFilteredStatus("Done");

    file.close();
}
