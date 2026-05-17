options gen2
options indenting = 4

require with_boost

struct A {
    f1: int
    f2: int
    callback: function<(): void>
}

struct B {
    f3: int
}

def get_f1(var a : A&) {
    return a.f1
}

def get_f2(var a : A&) {
    return a.f2
}

[export]
def main {
    var arrayOfA = [
        A(f1=1, f2=2),
        A(f1=3, f2=4),
    ]

    let f1 = with_(arrayOfA[0]) {
        _.f1 = 42
        return _.f1
    }

    with_ (arrayOfA[0]) {
        _.f2 = 43
    }

    var b = B(f3=100)
    with_(b) {
        _.f3 = 101
    }

    print("{f1}, {arrayOfA[0].f2}, {b.f3}")
}
