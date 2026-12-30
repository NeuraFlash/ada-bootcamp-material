// BrightRoof Solar seed data. Fictional company, people, addresses and prices.
// Safe to run more than once: each part is skipped if its records already exist.
// Part 1 (accounts, contacts, cases, products) and part 2 (legacy leads and opportunities) are checked separately,
// so an org seeded before part 2 existed gets only part 2.
// Run after the baseline is deployed and Service Desk Power is assigned to you.

Boolean serviceSeeded = [SELECT COUNT() FROM Account WHERE Name = 'Riverbend Residence' AND BillingPostalCode = '28560'] > 0;
Boolean salesSeeded = [SELECT COUNT() FROM Lead WHERE Email = 'grace.whitfield@example.com' AND Company = 'Whitfield Residence'] > 0;
if (serviceSeeded && salesSeeded) {
    System.debug('SEED skipped - seed data already present');
    return;
}
Integer addedProducts = 0;
Integer addedCases = 0;
Integer addedContacts = 0;

List<Account> accounts = new List<Account>();
if (!serviceSeeded) {
    // Accounts: name, region (blank = no region), street, city, postal code, type
    List<List<String>> rows = new List<List<String>>{
        new List<String>{'Henderson Residence', 'North', '210 Main St', 'Durham', '27701', 'Residential'},
        new List<String>{'Henderson Holdings LLC', 'North', '400 Main St', 'Raleigh', '27601', 'Commercial'},
        new List<String>{'Alvarado Residence', 'North', '118 Oak Ave', 'Raleigh', '27601', 'Residential'},
        new List<String>{'Northgate Elementary School', 'North', '900 School Rd', 'Durham', '27701', 'Commercial'},
        new List<String>{'Okonjo Residence', 'South', '75 Pine St', 'Fayetteville', '28301', 'Residential'},
        new List<String>{'Brannigan Residence', 'South', '312 Elm St', 'Lumberton', '28358', 'Residential'},
        new List<String>{'Southfield Distribution Center', 'South', '1500 Commerce Dr', 'Fayetteville', '28301', 'Commercial'},
        new List<String>{'Lindgren Residence', 'Coastal', '44 Harbor Dr', 'Wilmington', '28401', 'Residential'},
        new List<String>{'Tavares Residence', 'Coastal', '19 Bay St', 'Morehead City', '28557', 'Residential'},
        new List<String>{'Harbor View Storage', 'Coastal', '600 Port Rd', 'Wilmington', '28401', 'Commercial'},
        new List<String>{'Coastline Marine Supply', 'Coastal', '82 Waterfront Ave', 'Morehead City', '28557', 'Commercial'},
        new List<String>{'Riverbend Residence', null, '7 River Ln', 'New Bern', '28560', 'Residential'}
    };

    for (List<String> r : rows) {
        accounts.add(new Account(
            Name = r[0], Region__c = r[1], BillingStreet = r[2], BillingCity = r[3],
            BillingState = 'North Carolina', BillingPostalCode = r[4], BillingCountry = 'United States',
            Type = 'Customer', Industry = (r[5] == 'Commercial' ? 'Other' : null),
            Description = 'BrightRoof seed data'
        ));
    }
    insert accounts;

    List<Contact> contacts = new List<Contact>();
    List<String> firstNames = new List<String>{'Maya', 'Derek', 'Lucia', 'Paul', 'Ngozi', 'Kevin', 'Rachel', 'Erik', 'Joana', 'Simone', 'Victor', 'Hannah'};
    for (Integer i = 0; i < accounts.size(); i++) {
        String last = accounts[i].Name.split(' ')[0];
        contacts.add(new Contact(
            AccountId = accounts[i].Id, FirstName = firstNames[i], LastName = last,
            Email = firstNames[i].toLowerCase() + '.' + last.toLowerCase() + '@example.com',
            Phone = '555-01' + String.valueOf(10 + i)
        ));
    }
    insert contacts;

    // Existing service desk cases (from before the project)
    Id supportRt = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Support').getRecordTypeId();
    List<String> categories = new List<String>{'Install Problem', 'Warranty Claim', 'General'};
    List<String> statuses = new List<String>{'New', 'In Progress', 'Awaiting Customer', 'Closed'};
    List<String> subjects = new List<String>{
        'Inverter showing fault light', 'Panel loose after storm', 'Question about monthly bill',
        'Leak near roof penetration', 'Monitoring app not updating', 'Request copy of install paperwork'
    };
    List<String> origins = new List<String>{'Phone', 'Email', 'Web'};
    List<Case> cases = new List<Case>();
    for (Integer i = 0; i < 24; i++) {
        Integer a = Math.mod(i, accounts.size());
        cases.add(new Case(
            RecordTypeId = supportRt, AccountId = accounts[a].Id, ContactId = contacts[a].Id,
            Subject = subjects[Math.mod(i, subjects.size())],
            Category__c = categories[Math.mod(i, categories.size())],
            Status = statuses[Math.mod(i, statuses.size())],
            Origin = origins[Math.mod(i, origins.size())]
        ));
    }
    insert cases;

    // Products and the standard price book: system packages (fictional training prices)
    Pricebook2 std = [SELECT Id, IsActive FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
    if (!std.IsActive) { std.IsActive = true; update std; }
    List<List<Object>> pkgs = new List<List<Object>>{
        new List<Object>{'Residential 6 kW Package', 'PKG-RES-06', 'Residential Package', 15000},
        new List<Object>{'Residential 8 kW Package', 'PKG-RES-08', 'Residential Package', 19500},
        new List<Object>{'Residential 10 kW Package', 'PKG-RES-10', 'Residential Package', 24000},
        new List<Object>{'Residential 12 kW Package', 'PKG-RES-12', 'Residential Package', 28500},
        new List<Object>{'Residential 15 kW Package', 'PKG-RES-15', 'Residential Package', 35000},
        new List<Object>{'Commercial 25 kW Package', 'PKG-COM-25', 'Commercial Package', 55000},
        new List<Object>{'Commercial 50 kW Package', 'PKG-COM-50', 'Commercial Package', 105000}
    };
    List<Product2> products = new List<Product2>();
    for (List<Object> p : pkgs) {
        products.add(new Product2(Name = (String) p[0], ProductCode = (String) p[1], Family = (String) p[2], IsActive = true));
    }
    insert products;
    List<PricebookEntry> entries = new List<PricebookEntry>();
    for (Integer i = 0; i < products.size(); i++) {
        entries.add(new PricebookEntry(Pricebook2Id = std.Id, Product2Id = products[i].Id,
            UnitPrice = (Integer) pkgs[i][3], IsActive = true));
    }
    insert entries;
    addedContacts = contacts.size();
    addedCases = cases.size();
    addedProducts = products.size();
} else {
    accounts = [SELECT Id, Name FROM Account WHERE BillingState = 'North Carolina' AND Name IN ('Henderson Residence',
        'Alvarado Residence', 'Northgate Elementary School', 'Okonjo Residence', 'Southfield Distribution Center',
        'Tavares Residence') ORDER BY CreatedDate DESC];
}

// Part 2: legacy sales records from before the project: leads (two Qualified) and opportunities in the org's
// standard stages. Values are read from the org, so a fresh Developer Edition or scratch org works as it comes.
Integer addedLeads = 0;
Integer addedOpps = 0;
if (!salesSeeded) {
    Set<String> leadStatuses = new Set<String>();
    String defaultStatus;
    for (Schema.PicklistEntry pe : Lead.Status.getDescribe().getPicklistValues()) {
        if (pe.isActive()) { leadStatuses.add(pe.getValue()); }
        if (pe.isDefaultValue()) { defaultStatus = pe.getValue(); }
    }
    List<String> openStatuses = new List<String>();
    for (LeadStatus ls : [SELECT ApiName FROM LeadStatus WHERE IsConverted = false ORDER BY SortOrder]) {
        if (leadStatuses.contains(ls.ApiName)) { openStatuses.add(ls.ApiName); }
    }
    // Qualified if the org has it; otherwise the furthest open status, and the done line says so.
    String qualified = leadStatuses.contains('Qualified') ? 'Qualified' : openStatuses[openStatuses.size() - 1];
    // Leads: first name, last name, company, city, postal code, source, qualified?
    List<List<String>> leadRows = new List<List<String>>{
        new List<String>{'Grace', 'Whitfield', 'Whitfield Residence', 'Durham', '27701', 'Web', 'yes'},
        new List<String>{'Omar', 'Castellanos', 'Castellanos Auto Repair', 'Raleigh', '27601', 'Phone Inquiry', 'yes'},
        new List<String>{'Priya', 'Raman', 'Raman Residence', 'Fayetteville', '28301', 'Web', 'no'},
        new List<String>{'Dale', 'Mercer', 'Mercer Farm Supply', 'Lumberton', '28358', 'Partner Referral', 'no'},
        new List<String>{'Ines', 'Fontaine', 'Fontaine Residence', 'Wilmington', '28401', 'Web', 'no'},
        new List<String>{'Theo', 'Barros', 'Barros Seafood Co', 'Morehead City', '28557', 'Phone Inquiry', 'no'},
        new List<String>{'Megan', 'Lysander', 'Lysander Residence', 'New Bern', '28560', 'Other', 'no'},
        new List<String>{'Caleb', 'Ostrowski', 'Ostrowski Residence', 'Durham', '27701', 'Web', 'no'}
    };
    List<Lead> leads = new List<Lead>();
    for (Integer i = 0; i < leadRows.size(); i++) {
        List<String> r = leadRows[i];
        String status = r[6] == 'yes' ? qualified : openStatuses[Math.mod(i, openStatuses.size())];
        if (status == qualified && r[6] != 'yes') { status = defaultStatus != null ? defaultStatus : openStatuses[0]; }
        leads.add(new Lead(
            FirstName = r[0], LastName = r[1], Company = r[2], City = r[3], State = 'North Carolina', PostalCode = r[4],
            Country = 'United States', LeadSource = r[5], Status = status,
            Email = r[0].toLowerCase() + '.' + r[1].toLowerCase() + '@example.com',
            Description = 'BrightRoof seed data'
        ));
    }
    Database.DMLOptions dml = new Database.DMLOptions();
    dml.DuplicateRuleHeader.allowSave = true;
    Database.insert(leads, dml);
    addedLeads = leads.size();
    if (qualified != 'Qualified') {
        System.debug('SEED note - no Qualified lead status in this org; 2 leads use ' + qualified);
    }

    List<String> openStages = new List<String>();
    String wonStage;
    String lostStage;
    for (OpportunityStage st : [SELECT ApiName, IsClosed, IsWon FROM OpportunityStage WHERE IsActive = true ORDER BY SortOrder]) {
        if (!st.IsClosed) { openStages.add(st.ApiName); }
        else if (st.IsWon && wonStage == null) { wonStage = st.ApiName; }
        else if (!st.IsWon && lostStage == null) { lostStage = st.ApiName; }
    }
    // Opportunities: account (by seed name), package, amount, stage (index into the open stages, or won/lost), days to close
    List<List<Object>> oppRows = new List<List<Object>>{
        new List<Object>{'Henderson Residence', 'Residential 8 kW Package', 19500, 'open0', 30},
        new List<Object>{'Alvarado Residence', 'Residential 10 kW Package', 24000, 'open1', 45},
        new List<Object>{'Northgate Elementary School', 'Commercial 50 kW Package', 105000, 'open2', 60},
        new List<Object>{'Okonjo Residence', 'Residential 6 kW Package', 15000, 'open3', 20},
        new List<Object>{'Southfield Distribution Center', 'Commercial 25 kW Package', 55000, 'won', -30},
        new List<Object>{'Tavares Residence', 'Residential 12 kW Package', 28500, 'lost', -15}
    };
    Map<String, Id> accountIds = new Map<String, Id>();
    for (Account a : accounts) { accountIds.put(a.Name, a.Id); }
    List<Opportunity> opps = new List<Opportunity>();
    for (List<Object> r : oppRows) {
        String key = (String) r[3];
        String stage = key == 'won' ? wonStage : (key == 'lost' ? lostStage
            : openStages[Math.mod(Integer.valueOf(key.removeStart('open')), openStages.size())]);
        opps.add(new Opportunity(
            Name = (String) r[0] + ' - ' + (String) r[1], AccountId = accountIds.get((String) r[0]),
            Amount = (Integer) r[2], StageName = stage, CloseDate = Date.today().addDays((Integer) r[4]),
            Description = 'BrightRoof seed data'
        ));
    }
    insert opps;
    addedOpps = opps.size();
}

System.debug('SEED done - ' + (serviceSeeded ? 0 : accounts.size()) + ' accounts, ' + addedContacts + ' contacts, '
    + addedCases + ' cases, ' + addedProducts + ' products, ' + addedLeads + ' leads, ' + addedOpps + ' opportunities');
