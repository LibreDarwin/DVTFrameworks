#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdlib.h>
#include <string.h>

static void DVTCopyMethods(Class source, Class destination)
{
    unsigned int count = 0;
    Method *methods = class_copyMethodList(source, &count);
    if (methods == NULL) {
        return;
    }
    for (unsigned int index = 0; index < count; index++) {
        SEL selector = method_getName(methods[index]);
        const char *name = sel_getName(selector);
        if (strncmp(name, "dvt", 3) != 0 && strcmp(name, "rangeAtIndex:") != 0) {
            continue;
        }
        class_addMethod(destination, selector, method_getImplementation(methods[index]),
                        method_getTypeEncoding(methods[index]));
    }
    free(methods);
}

static void DVTCopyNamedMethod(Class source, Class destination, SEL selector, BOOL instanceMethod)
{
    Method method = instanceMethod ? class_getInstanceMethod(source, selector) : class_getClassMethod(source, selector);
    if (method == NULL) {
        return;
    }
    Class target = instanceMethod ? destination : object_getClass((id)destination);
    if (class_getInstanceMethod(target, selector) == NULL) {
        class_addMethod(target, selector, method_getImplementation(method),
                        method_getTypeEncoding(method));
    }
}

static Class DVTDuplicateClassWithMethod(const char *name, SEL selector)
{
    Class canonicalClass = objc_getClass(name);
    if (canonicalClass == Nil || class_getInstanceMethod(canonicalClass, selector) != NULL) {
        return Nil;
    }

    unsigned int count = 0;
    Class *classes = objc_copyClassList(&count);
    Class found = Nil;
    for (unsigned int index = 0; index < count; index++) {
        if (classes[index] != canonicalClass &&
            strcmp(class_getName(classes[index]), name) == 0 &&
            class_getInstanceMethod(classes[index], selector) != NULL) {
            found = classes[index];
            break;
        }
    }
    free(classes);
    return found;
}

void DVTInstallNSIndexSetMethods(void)
{
    Class indexSetSource = DVTDuplicateClassWithMethod("NSIndexSet",
                                                       sel_registerName("dvt_indexArray"));
    Class indexSetDestination = objc_getClass("NSIndexSet");
    if (indexSetSource != Nil && indexSetDestination != Nil) {
        const char *instanceSelectors[] = {
            "dvt_allIndexes",
            "dvt_indexArray",
            "dvt_arrayByApplyingBlock:",
            "dvt_indexesInRange:",
            "dvt_indexesPassingTest:",
            NULL,
        };
        for (const char **selector = instanceSelectors; *selector != NULL; selector++) {
            DVTCopyNamedMethod(indexSetSource, indexSetDestination,
                               sel_registerName(*selector), YES);
        }
        const char *classSelectors[] = {
            "dvt_indexSetWithIndexes:",
            "dvt_indexSetWithIndexArray:",
            NULL,
        };
        for (const char **selector = classSelectors; *selector != NULL; selector++) {
            DVTCopyNamedMethod(indexSetSource, indexSetDestination,
                               sel_registerName(*selector), NO);
        }
    }

    Class mutableIndexSetSource = DVTDuplicateClassWithMethod("NSMutableIndexSet",
                                                              sel_registerName("dvt_addIndex:shiftingLaterIndexes:"));
    Class mutableIndexSetDestination = objc_getClass("NSMutableIndexSet");
    if (mutableIndexSetSource != Nil && mutableIndexSetDestination != Nil) {
        DVTCopyNamedMethod(mutableIndexSetSource, mutableIndexSetDestination,
                           sel_registerName("dvt_addIndex:shiftingLaterIndexes:"), YES);
    }
}

__attribute__((constructor)) static void DVTInstallLocalFoundationMethods(void)
{
    unsigned int count = 0;
    Class *classes = objc_copyClassList(&count);
    if (classes == NULL) {
        return;
    }
    for (unsigned int index = 0; index < count; index++) {
        Class localClass = classes[index];
        const char *name = class_getName(localClass);
        if (strncmp(name, "NS", 2) != 0 ||
            strcmp(name, "NSIndexSet") == 0 || strcmp(name, "NSMutableIndexSet") == 0) {
            continue;
        }
        Class canonicalClass = objc_getClass(name);
        if (canonicalClass == NULL || canonicalClass == localClass) {
            continue;
        }
        DVTCopyMethods(localClass, canonicalClass);
        DVTCopyMethods(object_getClass((id)localClass), object_getClass((id)canonicalClass));
    }
    free(classes);
}
