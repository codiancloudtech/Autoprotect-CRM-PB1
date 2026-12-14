/**
 * Base class of the trigger handler framework.
 *
 * A trigger delegates to a subclass with {@code new MyHandler().run();}. The base class routes the
 * current trigger context to the matching virtual method, which a subclass overrides only for the
 * contexts it cares about. It also provides a per-handler bypass for data loads and tests.
 *
 * @example
 * public with sharing class AccountTriggerHandler extends TriggerHandler {
 *     public override void beforeInsert() {
 *         // work with Trigger.new
 *     }
 * }
 */
public virtual with sharing class TriggerHandler {
    private static final Set<String> BYPASSED_HANDLERS = new Set<String>();

    /**
     * Routes the current trigger context to the matching handler method. Does nothing outside a
     * trigger or when this handler is bypassed.
     */
    public void run() {
        if (!Trigger.isExecuting || Trigger.operationType == null || isBypassed()) {
            return;
        }
        switch on Trigger.operationType {
            when BEFORE_INSERT {
                beforeInsert();
            }
            when BEFORE_UPDATE {
                beforeUpdate();
            }
            when BEFORE_DELETE {
                beforeDelete();
            }
            when AFTER_INSERT {
                afterInsert();
            }
            when AFTER_UPDATE {
                afterUpdate();
            }
            when AFTER_DELETE {
                afterDelete();
            }
            when AFTER_UNDELETE {
                afterUndelete();
            }
        }
    }

    /**
     * Skips the named handler for the rest of the transaction, or until {@link #clearBypass}.
     *
     * @param handlerName The handler class name, for example {@code 'PolicyTriggerHandler'}
     */
    public static void bypass(String handlerName) {
        BYPASSED_HANDLERS.add(handlerName);
    }

    /**
     * Re-enables a handler previously bypassed.
     *
     * @param handlerName The handler class name
     */
    public static void clearBypass(String handlerName) {
        BYPASSED_HANDLERS.remove(handlerName);
    }

    /**
     * Re-enables every bypassed handler.
     */
    public static void clearAllBypasses() {
        BYPASSED_HANDLERS.clear();
    }

    /**
     * @param handlerName The handler class name
     * @return True when the named handler is currently bypassed
     */
    public static Boolean isBypassed(String handlerName) {
        return BYPASSED_HANDLERS.contains(handlerName);
    }

    @TestVisible
    protected virtual void beforeInsert() {
    }

    @TestVisible
    protected virtual void beforeUpdate() {
    }

    @TestVisible
    protected virtual void beforeDelete() {
    }

    @TestVisible
    protected virtual void afterInsert() {
    }

    @TestVisible
    protected virtual void afterUpdate() {
    }

    @TestVisible
    protected virtual void afterDelete() {
    }

    @TestVisible
    protected virtual void afterUndelete() {
    }

    private Boolean isBypassed() {
        return BYPASSED_HANDLERS.contains(getHandlerName());
    }

    private String getHandlerName() {
        return String.valueOf(this).substringBefore(':');
    }
}